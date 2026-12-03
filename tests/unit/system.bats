#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
	FAKE_BIN="$BATS_TEST_TMPDIR/fakebin"
	mkdir -p "$FAKE_BIN"
	# The host's sbin directories must not satisfy the requirement checks.
	export CONQUE_SBIN_DIRS="$BATS_TEST_TMPDIR/no-sbin"
}

provide() {
	local c
	for c in "$@"; do
		printf '#!/bin/sh\n' >"$FAKE_BIN/$c"
		chmod +x "$FAKE_BIN/$c"
	done
}

@test "nothing is missing when every command exists" {
	provide zsh git curl tar gzip xz fc-cache find usermod
	PATH="$FAKE_BIN" run conque_missing_requirements
	[ -z "$output" ]
}

@test "missing commands are listed with CA certificates" {
	provide git curl tar gzip xz find usermod
	PATH="$FAKE_BIN" run conque_missing_requirements
	[ "$(echo "$output" | tr '\n' ' ')" = "zsh fontconfig ca-certificates " ]
}

@test "missing requirements are installed with distribution package names" {
	provide git curl tar gzip xz fc-cache find
	conque_register_adapter fakepm fake
	conque_pkg_fakepm_package() { [[ "$1" == usermod ]] && echo shadow || echo "$1"; }
	conque_pkg_fakepm_install() { echo "$*" >"$BATS_TEST_TMPDIR/installed"; }
	PATH="$FAKE_BIN" conque_ensure_requirements fakepm 2>/dev/null
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "zsh shadow ca-certificates" ]
}

@test "dnf maps usermod to shadow-utils" {
	[ "$(conque_pkg_dnf_package usermod)" = "shadow-utils" ]
	[ "$(conque_pkg_dnf_package zsh)" = "zsh" ]
}

@test "apt maps xz and usermod to Debian package names" {
	[ "$(conque_pkg_apt_package xz)" = "xz-utils" ]
	[ "$(conque_pkg_apt_package usermod)" = "passwd" ]
	[ "$(conque_pkg_apt_package zsh)" = "zsh" ]
}

@test "pacman maps usermod to shadow" {
	[ "$(conque_pkg_pacman_package usermod)" = "shadow" ]
	[ "$(conque_pkg_pacman_package xz)" = "xz" ]
}

@test "adapters install through root with non-interactive flags" {
	conque_run_as_root() { echo "$*" >>"$BATS_TEST_TMPDIR/cmds"; }
	conque_pkg_apt_install zsh
	conque_pkg_pacman_install zsh
	conque_pkg_dnf_install zsh
	grep -q 'DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends zsh' "$BATS_TEST_TMPDIR/cmds"
	grep -q 'pacman -S --needed --noconfirm zsh' "$BATS_TEST_TMPDIR/cmds"
	grep -q 'dnf install -y --setopt=install_weak_deps=False zsh' "$BATS_TEST_TMPDIR/cmds"
	# pacman never refreshes nor upgrades the system on its own.
	refute grep -qE 'pacman -S[a-z]*[yu]' "$BATS_TEST_TMPDIR/cmds"
}

@test "a failed pacman install asks for a system upgrade, then a new run" {
	conque_run_as_root() {
		echo "error: target not found: zsh" >&2
		return 1
	}
	run conque_pkg_pacman_install zsh git
	[ "$status" -ne 0 ]
	[[ "$output" == *"pacman could not install: zsh git."* ]]
	[[ "$output" == *'update the system with "sudo pacman -Syu", then run Conque again.'* ]]
	conque_i18n_load fr
	run conque_pkg_pacman_install zsh
	[[ "$output" == *"mettez le système à jour avec « sudo pacman -Syu », puis relancez Conque."* ]]
}

@test "zsh is taken from /etc/shells when listed" {
	provide zsh
	printf '/bin/sh\n# comment\n%s/zsh\n' "$FAKE_BIN" >"$BATS_TEST_TMPDIR/shells"
	CONQUE_SHELLS_FILE="$BATS_TEST_TMPDIR/shells" run conque_zsh_path
	[ "$output" = "$FAKE_BIN/zsh" ]
}

@test "login shell is unchanged when already set" {
	conque_login_shell() { echo /usr/bin/zsh; }
	conque_run_as_root() {
		echo "unexpected" >&2; return 1
	}
	conque_set_login_shell /usr/bin/zsh
}

@test "login shell change goes through usermod as root" {
	conque_login_shell() { echo /bin/bash; }
	conque_run_as_root() { echo "$*" >"$BATS_TEST_TMPDIR/cmd"; }
	conque_set_login_shell /usr/bin/zsh 2>/dev/null
	[ "$(cat "$BATS_TEST_TMPDIR/cmd")" = "usermod --shell /usr/bin/zsh $(id -un)" ]
}

@test "icon themes fall back to plain when the font cannot be installed" {
	conque_install_font() { return 1; }
	run conque_apply_font tokyo-night
	[ "${lines[-1]}" = "plain" ]
	[[ "$output" == *"plain theme"* ]]
}

@test "the plain theme does not install a font" {
	conque_install_font() { echo "unexpected"; }
	run conque_apply_font plain
	[ "$output" = "plain" ]
}

@test "zsh check passes when the config loads even if zshrc.local fails last" {
	fake="$BATS_TEST_TMPDIR/zsh"
	# Fake zsh: defines mkcd like zshrc.zsh, then runs a failing last command.
	printf '#!/usr/bin/env bash\nmkcd() { :; }\nfalse\neval "$3"\n' >"$fake"
	chmod +x "$fake"
	conque_zsh_loads "$fake"
}

@test "zsh check fails when the config stops before its end" {
	fake="$BATS_TEST_TMPDIR/zsh"
	printf '#!/usr/bin/env bash\neval "$3"\n' >"$fake"
	chmod +x "$fake"
	refute conque_zsh_loads "$fake"
}

@test "the font is found in a very long fc-list output with pipefail on" {
	# A desktop with many fonts: the match comes first, then 200000 more lines.
	cat >"$FAKE_BIN/fc-list" <<'FAKE'
#!/usr/bin/env bash
echo "JetBrainsMono Nerd Font"
for ((i = 0; i < 200000; i++)); do echo "Some Other Font $i"; done
FAKE
	chmod +x "$FAKE_BIN/fc-list"
	set -o pipefail
	PATH="$FAKE_BIN:$PATH" conque_font_installed
}

@test "the font is not found when fc-list does not list it" {
	printf '#!/bin/sh\necho "DejaVu Sans"\n' >"$FAKE_BIN/fc-list"
	chmod +x "$FAKE_BIN/fc-list"
	set -o pipefail
	PATH="$FAKE_BIN:$PATH" refute conque_font_installed
}

@test "a failed font install writes its cause to the log" {
	export CONQUE_LOG_FILE="$BATS_TEST_TMPDIR/install.log"
	: >"$CONQUE_LOG_FILE"
	conque_fetch_archive() { touch "$2/JetBrainsMonoNerdFont-Regular.ttf"; }
	printf '#!/bin/sh\necho "fc-cache: cannot write cache" >&2\nexit 1\n' >"$FAKE_BIN/fc-cache"
	printf '#!/bin/sh\necho "DejaVu Sans"\n' >"$FAKE_BIN/fc-list"
	chmod +x "$FAKE_BIN/fc-cache" "$FAKE_BIN/fc-list"
	PATH="$FAKE_BIN:$PATH" run conque_install_font
	[ "$status" -eq 1 ]
	grep -q 'fc-cache: cannot write cache' "$CONQUE_LOG_FILE"
	grep -q 'fc-list does not list "JetBrainsMono Nerd Font"' "$CONQUE_LOG_FILE"
	grep -q 'JetBrainsMonoNerdFont-Regular.ttf' "$CONQUE_LOG_FILE"
}

@test "the final message advises the font only for an icon theme with the font installed" {
	conque_font_installed() { return 0; }
	[[ "$(conque_done_message tokyo-night)" == *"JetBrainsMono Nerd Font"* ]]
	[[ "$(conque_done_message plain)" != *"Nerd Font"* ]]
	conque_font_installed() { return 1; }
	[[ "$(conque_done_message tokyo-night)" != *"Nerd Font"* ]]
	[[ "$(conque_done_message minimal)" != *"Nerd Font"* ]]
	[[ "$(conque_done_message tokyo-night)" == "Done. Open a new terminal to use zsh." ]]
}

@test "a failed font download falls back to the plain theme without stopping" {
	export CONQUE_LOG_FILE="$BATS_TEST_TMPDIR/install.log"
	: >"$CONQUE_LOG_FILE"
	curl() { return 22; }
	# Strict mode and a failure mark, as in a real install.
	export -f curl
	CONQUE_FAILED_MARK="$BATS_TEST_TMPDIR/.failed"
	run bash -c 'set -Eeuo pipefail; source "$CONQUE_ROOT/tests/helpers.bash"; load_core; CONQUE_FAILED_MARK="$1"; conque_apply_font tokyo-night; echo "still running"' _ "$CONQUE_FAILED_MARK"
	[ "$status" -eq 0 ]
	[ "${lines[-2]}" = "plain" ]
	[ "${lines[-1]}" = "still running" ]
	[[ "$output" == *"could not be installed (details in "* ]]
	[ ! -e "$CONQUE_FAILED_MARK" ]
	grep -q 'download failed' "$CONQUE_LOG_FILE"
}

@test "a font archive that cannot be extracted falls back to the plain theme" {
	export CONQUE_LOG_FILE="$BATS_TEST_TMPDIR/install.log"
	: >"$CONQUE_LOG_FILE"
	echo "not an archive" >"$BATS_TEST_TMPDIR/broken"
	BROKEN_SHA="$(sha256sum "$BATS_TEST_TMPDIR/broken" | cut -d' ' -f1)"
	conque_binary_entry() { printf '3.5.1\t%s\thttps://example.invalid/font.tar.xz\n' "$BROKEN_SHA"; }
	curl() {
		while (($#)); do
			[[ "$1" == "-o" ]] && cp "$BATS_TEST_TMPDIR/broken" "$2"
			shift
		done
	}
	run conque_apply_font tokyo-night
	[ "$status" -eq 0 ]
	[ "${lines[-1]}" = "plain" ]
	grep -q 'extraction failed' "$CONQUE_LOG_FILE"
}

@test "a required tool that cannot be downloaded still stops the install" {
	curl() { return 22; }
	run conque_install_binary fzf "$BATS_TEST_TMPDIR/bin"
	[ "$status" -eq 1 ]
	[[ "$output" == *"download failed"* ]]
}

@test "an installed font from the same archive is not downloaded again" {
	dir="$(conque_font_dir)"
	mkdir -p "$dir"
	conque_binary_entry nerd-font | cut -f2 >"$dir/.conque-font.sha256"
	conque_font_installed() { return 0; }
	curl() {
		echo "unexpected download" >&2
		return 22
	}
	run conque_install_font
	[ "$status" -eq 0 ]
	[[ "$output" != *"unexpected download"* ]]
}

@test "an installed font records its archive digest" {
	conque_fetch_archive() { touch "$2/JetBrainsMonoNerdFont-Regular.ttf"; }
	conque_font_installed() { return 0; }
	conque_install_font
	[ "$(cat "$(conque_font_dir)/.conque-font.sha256")" = "$(conque_binary_entry nerd-font | cut -f2)" ]
}

@test "usermod in an sbin directory outside PATH is not missing" {
	sbin="$BATS_TEST_TMPDIR/sbin"
	mkdir -p "$sbin"
	printf '#!/bin/sh\n' >"$sbin/usermod"
	chmod +x "$sbin/usermod"
	provide zsh git curl tar gzip xz fc-cache find
	PATH="$FAKE_BIN" CONQUE_SBIN_DIRS="$sbin" run conque_missing_requirements
	[ -z "$output" ]
	PATH="$FAKE_BIN" run conque_missing_requirements
	[ "$(echo "$output" | tr '\n' ' ')" = "usermod ca-certificates " ]
}

# Early root access check (conque_check_privileges).
privileges_setup() {
	conque_is_root() { return 1; }
	conque_missing_requirements() { :; }
	conque_zsh_path() { echo /usr/bin/zsh; }
	conque_login_shell() { echo /bin/bash; }
	conque_root_available() {
		echo asked >>"$BATS_TEST_TMPDIR/asked"
		return "${ROOT_STATUS:-0}"
	}
}

@test "root access is not asked when nothing needs it" {
	privileges_setup
	conque_login_shell() { echo /usr/bin/zsh; }
	run conque_check_privileges
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	[ ! -e "$BATS_TEST_TMPDIR/asked" ]
}

@test "root access is checked before the install when the login shell must change" {
	privileges_setup
	conque_check_privileges
	[ -e "$BATS_TEST_TMPDIR/asked" ]
	[ "$CONQUE_KEEP_LOGIN_SHELL" -eq 0 ]
}

@test "without root access the login shell is kept and the install goes on" {
	privileges_setup
	ROOT_STATUS=1
	conque_check_privileges 2>"$BATS_TEST_TMPDIR/err"
	[ "$CONQUE_KEEP_LOGIN_SHELL" -eq 1 ]
	grep -q 'your login shell will not be changed' "$BATS_TEST_TMPDIR/err"
}

@test "missing packages without root access stop before anything changes" {
	privileges_setup
	conque_missing_requirements() { printf 'zsh\ngit\n'; }
	ROOT_STATUS=1
	run conque_check_privileges
	[ "$status" -eq 1 ]
	[[ "$output" == *"missing base packages (zsh git)"* ]]
	[[ "$output" == *"Nothing was changed"* ]]
}

@test "running as root warns that the root account is configured" {
	privileges_setup
	conque_is_root() { return 0; }
	run conque_check_privileges
	[ "$status" -eq 0 ]
	[[ "$output" == *"running as root"* ]]
	[ ! -e "$BATS_TEST_TMPDIR/asked" ]
}

@test "sudo that refuses the account means no root access" {
	conque_is_root() { return 1; }
	provide sudo
	PATH="$FAKE_BIN:$PATH"
	printf '#!/bin/sh\nexit 1\n' >"$FAKE_BIN/sudo"
	run conque_root_available
	[ "$status" -ne 0 ]
	printf '#!/bin/sh\n[ "$1" = -v ]\n' >"$FAKE_BIN/sudo"
	conque_root_available
}

@test "during a logged run the package manager output goes to the log only" {
	CONQUE_LOG_FILE="$BATS_TEST_TMPDIR/install.log"
	conque_run_as_root() { printf 'line %s\n' 1 2 3; }
	run conque_run_pkg apt-get install zsh
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	[ "$(grep -c '^line' "$CONQUE_LOG_FILE")" -eq 3 ]
}

@test "a failed package manager command shows its last lines and keeps its status" {
	CONQUE_LOG_FILE="$BATS_TEST_TMPDIR/install.log"
	conque_run_as_root() {
		seq 1 50
		echo "E: Unable to locate package zsh" >&2
		return 100
	}
	run conque_run_pkg apt-get install zsh
	[ "$status" -eq 100 ]
	[[ "$output" == *"E: Unable to locate package zsh"* ]]
	[ "$(wc -l <<<"$output")" -le 20 ]
	grep -qx 1 "$CONQUE_LOG_FILE"
}

@test "outside a logged run the package manager output stays on the terminal" {
	unset CONQUE_LOG_FILE
	conque_run_as_root() { echo "visible"; }
	run conque_run_pkg dnf install zsh
	[ "$output" = "visible" ]
}
