#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Failure reports of the uninstall. Each case installs a backup of two files,
# then runs the real uninstall in a separate bash with the options of bin/conque.

setup() {
	load ../helpers
	DRIVER="$BATS_TEST_TMPDIR/driver.sh"
	cat >"$DRIVER" <<'DRIVER'
set -Eeuo pipefail
source "$CONQUE_ROOT/tests/helpers.bash"
load_core
conque_i18n_load "${TEST_LANG:-en}"
conque_login_shell() { echo /usr/bin/zsh; }
EXTRA="$HOME/.config/conque-test/extra.conf"
conque_managed_files() { printf '%s\n' "$HOME/.zshrc" "$EXTRA"; }
# Original files, backed up with bash as the original login shell.
mkdir -p "${EXTRA%/*}" "$(conque_font_dir)"
echo "my zshrc" >"$HOME/.zshrc"
echo "my extra" >"$EXTRA"
mkdir -p "$(conque_state_dir)"
conque_backup_once 2>/dev/null
echo /bin/bash >"$(conque_state_dir)/original-shell"
echo "conque zshrc" >"$HOME/.zshrc"
# Root commands run directly; a fake usermod records or fails.
conque_run_as_root() { "$@"; }
mkdir -p "$BATS_TEST_TMPDIR/fakebin"
printf '#!/bin/sh\nexit %s\n' "${TEST_USERMOD_STATUS:-0}" >"$BATS_TEST_TMPDIR/fakebin/usermod"
chmod +x "$BATS_TEST_TMPDIR/fakebin/usermod"
PATH="$BATS_TEST_TMPDIR/fakebin:$PATH"
eval "${TEST_SABOTAGE:-}"
conque_run_logged uninstall conque_uninstall
echo "not reached"
DRIVER
	export BATS_TEST_TMPDIR
	STATE="$BATS_TEST_TMPDIR/home/.local/share/conque/state"
	# Turns the directory of the second file into a plain file: its restore fails.
	BREAK_SECOND='rm -rf "${EXTRA%/*}"; echo blocker >"${EXTRA%/*}"'
}

@test "a failure in the middle of the restore says what is back and what is not" {
	TEST_SABOTAGE="$BREAK_SECOND" run bash "$DRIVER"
	echo "$output"
	[ "$status" -ne 0 ]
	[[ "$output" != *"not reached"* ]]
	[[ "$output" == *"Uninstall failed at step: restore of the configuration files"* ]]
	[[ "$output" != *"Command:"* ]]
	grep -qF "Command: cp -a -- $STATE/files/1 $BATS_TEST_TMPDIR/home/.config/conque-test/extra.conf" \
		"$BATS_TEST_TMPDIR/home/.local/state/conque/uninstall.log"
	[[ "$output" == *"Exit code: $status"* ]]
	[[ "$output" == *"Full log: $BATS_TEST_TMPDIR/home/.local/state/conque/uninstall.log"* ]]
	# The first file is back, the second one is listed with the command to finish.
	[ "$(cat "$BATS_TEST_TMPDIR/home/.zshrc")" = "my zshrc" ]
	[[ "$output" == *$'Already back in place:\n  - '"$BATS_TEST_TMPDIR/home/.zshrc"* ]]
	[[ "$output" == *"Still to do by hand, in this order:"* ]]
	[[ "$output" == *"  - $BATS_TEST_TMPDIR/home/.config/conque-test/extra.conf: cp -a -- $STATE/files/1 $BATS_TEST_TMPDIR/home/.config/conque-test/extra.conf"* ]]
	[[ "$output" == *"  - login shell /bin/bash: sudo usermod --shell /bin/bash $(id -un)"* ]]
	[[ "$output" == *"  - font removal: rm -rf -- "* ]]
	[[ "$output" == *"  - removal of the Conque files (backup included: do it last): rm -rf -- "* ]]
	[[ "$output" == *"Backup: $STATE (backup.tsv lists each file"* ]]
	# The backup and the log are kept for the manual steps.
	[ "$(cat "$STATE/files/1")" = "my extra" ]
	grep -q 'my extra' "$STATE/files/1"
	[ -e "$BATS_TEST_TMPDIR/home/.local/state/conque/uninstall.log" ]
}

@test "a failed login shell restore lists the files as restored and the shell as pending" {
	TEST_USERMOD_STATUS=4 run bash "$DRIVER"
	[ "$status" -eq 4 ]
	[[ "$output" == *"Uninstall failed at step: restore of the login shell"* ]]
	[[ "$output" == *"Exit code: 4"* ]]
	[[ "$output" == *$'Already back in place:\n  - '"$BATS_TEST_TMPDIR/home/.zshrc"$'\n  - '"$BATS_TEST_TMPDIR/home/.config/conque-test/extra.conf"* ]]
	[[ "$output" == *"Still to do by hand, in this order:"$'\n'"  - login shell /bin/bash: sudo usermod"* ]]
	[ -d "$STATE" ]
}

@test "the uninstall failure report follows the French locale" {
	TEST_LANG=fr TEST_SABOTAGE="$BREAK_SECOND" run bash "$DRIVER"
	[ "$status" -ne 0 ]
	[[ "$output" == *"La désinstallation a échoué à l'étape : restauration des fichiers de configuration"* ]]
	[[ "$output" == *"Déjà remis en place :"* ]]
	[[ "$output" == *"Reste à faire à la main, dans cet ordre :"* ]]
	[[ "$output" == *"  - shell de connexion /bin/bash: sudo usermod"* ]]
	[[ "$output" == *"Sauvegarde : $STATE"* ]]
	[[ "$output" == *"Journal complet : "*"uninstall.log"* ]]
}

@test "a successful uninstall removes everything and reports no failure" {
	run bash "$DRIVER"
	[ "$status" -eq 0 ]
	[[ "$output" == *"not reached"* ]]
	[[ "$output" != *"failed"* ]]
	[ "$(cat "$BATS_TEST_TMPDIR/home/.zshrc")" = "my zshrc" ]
	[ ! -e "$BATS_TEST_TMPDIR/home/.local/share/conque" ]
	[ ! -e "$BATS_TEST_TMPDIR/home/.local/state/conque" ]
	[[ "$output" == *'run "exec /bin/bash -l" to leave zsh in this one'* ]]
}
