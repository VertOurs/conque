#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	export HOME="$BATS_TEST_TMPDIR/home"
	mkdir -p "$HOME"
	export LANG=C
	unset LC_ALL LC_MESSAGES ZDOTDIR
}

@test "version prints the version" {
	run "$CONQUE_ROOT/bin/conque" --version
	[ "$status" -eq 0 ]
	[[ "$output" =~ ^conque\ [0-9]+\.[0-9]+\.[0-9]+$ ]]
}

@test "help is shown without arguments" {
	run "$CONQUE_ROOT/bin/conque"
	[ "$status" -eq 0 ]
	[[ "$output" == *"Usage: conque"* ]]
}

@test "help follows LANG" {
	LANG=fr_FR.UTF-8 run "$CONQUE_ROOT/bin/conque" --help
	[[ "$output" == *"Utilisation : conque"* ]]
}

@test "unknown command fails" {
	run "$CONQUE_ROOT/bin/conque" frobnicate
	[ "$status" -eq 1 ]
	[[ "$output" == *"unknown command: frobnicate"* ]]
}

@test "install rejects an unknown pack" {
	run "$CONQUE_ROOT/bin/conque" install --pack huge --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"unknown pack: huge"* ]]
}

@test "install rejects an unknown theme" {
	run "$CONQUE_ROOT/bin/conque" install --theme neon --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"unknown theme: neon"* ]]
}

@test "install rejects an unknown extension" {
	CONQUE_OS_RELEASE="$CONQUE_ROOT/tests/fixtures/os-release/gentoo" \
		run "$CONQUE_ROOT/bin/conque" install --extensions fzf,nope --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"unknown extension: nope"* ]]
}

@test "pack and extensions cannot be combined" {
	run "$CONQUE_ROOT/bin/conque" install --pack full --extensions fzf --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"either --pack or --extensions"* ]]
}

@test "an option without value is rejected" {
	run "$CONQUE_ROOT/bin/conque" install --pack
	[ "$status" -eq 1 ]
	[[ "$output" == *"option --pack needs a value"* ]]
}

@test "install refuses NixOS and points to the flake" {
	CONQUE_OS_RELEASE="$CONQUE_ROOT/tests/fixtures/os-release/nixos" \
		run "$CONQUE_ROOT/bin/conque" install --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"Home Manager module"* ]]
}

@test "install refuses an unsupported distribution" {
	CONQUE_OS_RELEASE="$CONQUE_ROOT/tests/fixtures/os-release/gentoo" \
		run "$CONQUE_ROOT/bin/conque" install --yes
	[ "$status" -eq 1 ]
	[[ "$output" == *"unsupported distribution: Gentoo Linux"* ]]
}

@test "uninstall without install succeeds" {
	run "$CONQUE_ROOT/bin/conque" uninstall --yes
	[ "$status" -eq 0 ]
	[[ "$output" == *"not installed"* ]]
}

@test "started with a POSIX sh, conque asks for Bash instead of failing on syntax" {
	command -v dash >/dev/null || skip "dash is not installed"
	run dash "$CONQUE_ROOT/bin/conque" version
	[ "$status" -eq 1 ]
	[[ "$output" == *"conque needs Bash"* ]]
	[[ "$output" != *"Bad substitution"* && "$output" != *"Illegal option"* ]]
}
