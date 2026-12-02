#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
	FAKE_BIN="$BATS_TEST_TMPDIR/fakebin"
	mkdir -p "$FAKE_BIN"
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
	grep -q 'pacman -Syu --needed --noconfirm zsh' "$BATS_TEST_TMPDIR/cmds"
	grep -q 'dnf install -y --setopt=install_weak_deps=False zsh' "$BATS_TEST_TMPDIR/cmds"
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
	run conque_apply_font icons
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
	! conque_zsh_loads "$fake"
}
