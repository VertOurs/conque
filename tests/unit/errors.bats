#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Failure reports of the install. Each case runs the real install flow in a
# separate bash with the same options as bin/conque, with the system steps stubbed.

setup() {
	load ../helpers
	DRIVER="$BATS_TEST_TMPDIR/driver.sh"
	cat >"$DRIVER" <<'DRIVER'
set -Eeuo pipefail
source "$CONQUE_ROOT/tests/helpers.bash"
load_core
conque_i18n_load "${TEST_LANG:-en}"
echo "mine" >"$HOME/.zshrc"
if [[ -z "${TEST_REAL_PREFLIGHT:-}" ]]; then
	conque_preflight() { echo dnf; }
fi
conque_ensure_requirements() { :; }
conque_check_privileges() { CONQUE_KEEP_LOGIN_SHELL=0; }
conque_login_shell() { echo /bin/bash; }
conque_sync_binaries() { :; }
conque_install_antidote() { :; }
# antidote runs through zsh: a fake zsh executable fails with status 7.
mkdir -p "$BATS_TEST_TMPDIR/fakebin"
printf '#!/bin/sh\necho "antidote: clone failed" >&2\nexit 7\n' >"$BATS_TEST_TMPDIR/fakebin/zsh"
chmod +x "$BATS_TEST_TMPDIR/fakebin/zsh"
PATH="$BATS_TEST_TMPDIR/fakebin:$PATH"
eval "${TEST_STUBS:-}"
conque_run_logged install conque_install tokyo-night zsh-autosuggestions
echo "not reached"
DRIVER
	export BATS_TEST_TMPDIR
}

@test "a failing antidote run is reported with step, status, log and backup" {
	run bash "$DRIVER"
	[ "$status" -eq 7 ]
	[[ "$output" == *"Installation failed at step: zsh plugins (antidote)"* ]]
	# The terminal shows no command; the log has it with the variables replaced.
	[[ "$output" != *"Command:"* ]]
	[[ "$output" == *"Exit code: 7"* ]]
	log="$BATS_TEST_TMPDIR/home/.local/state/conque/install.log"
	[[ "$output" == *"Full log: $log"* ]]
	[[ "$output" == *"The backup of your previous configuration is intact in $BATS_TEST_TMPDIR/home/.local/share/conque/state."* ]]
	[[ "$output" == *"To go back to it: $CONQUE_ROOT/bin/conque uninstall"* ]]
	[[ "$output" != *"not reached"* ]]
	# The log holds the install output, the backup and ~/.zshrc are untouched.
	grep -q "Installing zsh plugins" "$log"
	grep -q "antidote: clone failed" "$log"
	grep -qF "Command: zsh -fc" "$log"
	grep -qF "conque $BATS_TEST_TMPDIR/home/.local/share/conque/antidote $BATS_TEST_TMPDIR/home/.local/share/conque/plugins.txt" "$log"
	refute grep -qE 'Command:.*\$(home|list|stage)' "$log"
	# The trace used to find the command is removed with the rest only on success.
	[ -e "$BATS_TEST_TMPDIR/home/.local/state/conque/install.trace" ]
	[ "$(cat "$BATS_TEST_TMPDIR/home/.local/share/conque/state/files/0")" = "mine" ]
	[ "$(cat "$BATS_TEST_TMPDIR/home/.zshrc")" = "mine" ]
}

@test "the failure report follows the French locale" {
	TEST_LANG=fr run bash "$DRIVER"
	[ "$status" -eq 7 ]
	[[ "$output" == *"L'installation a échoué à l'étape : extensions zsh (antidote)"* ]]
	[[ "$output" == *"Code de sortie : 7"* ]]
	[[ "$output" == *"Journal complet : "* ]]
	[[ "$output" == *"Pour y revenir : "*"/bin/conque uninstall"* ]]
}

@test "a failure before the backup says nothing was modified" {
	TEST_STUBS='conque_ensure_requirements() { return 100; }' run bash "$DRIVER"
	[ "$status" -eq 100 ]
	[[ "$output" == *"Installation failed at step: base packages"* ]]
	[[ "$output" == *"No file was modified yet"* ]]
	[ ! -e "$BATS_TEST_TMPDIR/home/.local/share/conque/state" ]
}

@test "an error already explained by the core is not reported twice" {
	TEST_REAL_PREFLIGHT=1 CONQUE_OS_RELEASE="$CONQUE_ROOT/tests/fixtures/os-release/gentoo" run bash "$DRIVER"
	[ "$status" -eq 1 ]
	[[ "$output" == *"unsupported distribution: Gentoo Linux"* ]]
	[[ "$output" != *"Installation failed at step"* ]]
}

@test "a successful install leaves no failure report" {
	TEST_STUBS='conque_bundle_plugins() { :; }; conque_apply_font() { echo plain; }; conque_render_starship() { :; }; conque_zsh_loads() { :; }; conque_set_login_shell() { :; }; conque_zsh_path() { echo /bin/zsh; }' run bash "$DRIVER"
	[ "$status" -eq 0 ]
	[[ "$output" == *"not reached"* ]]
	[[ "$output" != *"failed"* ]]
}

@test "a failed step leaves the command output in the log, not only the report" {
	# zsh fails to load the configuration and explains why on stderr.
	TEST_STUBS='conque_bundle_plugins() { :; }; conque_apply_font() { echo plain; }; conque_render_starship() { :; }; conque_set_login_shell() { :; }
printf "#!/bin/sh\necho \"zshrc.zsh:12: parse error near done\" >&2\nexit 1\n" >"$BATS_TEST_TMPDIR/fakebin/zsh"
conque_zsh_path() { echo "$BATS_TEST_TMPDIR/fakebin/zsh"; }' run bash "$DRIVER"
	[ "$status" -eq 1 ]
	[[ "$output" == *"zsh failed to start"* ]]
	log="$BATS_TEST_TMPDIR/home/.local/state/conque/install.log"
	grep -q 'zshrc.zsh:12: parse error near done' "$log"
	grep -q 'zsh failed to start' "$log"
}

@test "a successful install leaves no trace file and no tracing on" {
	TEST_STUBS='conque_bundle_plugins() { :; }; conque_apply_font() { echo plain; }; conque_render_starship() { :; }; conque_zsh_loads() { :; }; conque_set_login_shell() { :; }; conque_zsh_path() { echo /bin/zsh; }' run bash "$DRIVER"
	[ "$status" -eq 0 ]
	[ ! -e "$BATS_TEST_TMPDIR/home/.local/state/conque/install.trace" ]
	[[ "$output" != *"+conque>"* ]]
}

@test "a trace already on (bash -x, kcov) is left alone" {
	run bash -c '
		exec 2>/dev/null
		source "$CONQUE_ROOT/tests/helpers.bash"
		load_core
		CONQUE_LOG_FILE="$BATS_TEST_TMPDIR/install.log"
		PS4="+outer> "
		set -x
		conque_trap_errors install
		{ set +x; } 2>/dev/null
		printf "PS4=%s TRACE=%s\n" "$PS4" "$CONQUE_TRACE"
	'
	[ "$output" = "PS4=+outer>  TRACE=" ]
	[ ! -e "$BATS_TEST_TMPDIR/install.trace" ]
}

@test "a login shell that cannot be changed ends the install with the command to run" {
	TEST_STUBS='
		conque_bundle_plugins() { :; }
		conque_apply_font() { echo plain; }
		conque_render_starship() { :; }
		conque_zsh_loads() { return 0; }
		conque_zsh_path() { echo /usr/bin/zsh; }
		conque_run_as_root() { echo "sudo: a password is required" >&2; return 1; }
	' run bash "$DRIVER"
	[[ "$output" == *"Done."* ]]
	[[ "$output" == *"your login shell was not changed"* ]]
	[[ "$output" == *"chsh -s /usr/bin/zsh"* ]]
	[[ "$output" != *"Installation failed"* ]]
	grep -q 'Managed by Conque' "$BATS_TEST_TMPDIR/home/.zshrc"
}
