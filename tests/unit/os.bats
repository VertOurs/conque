#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
}

use_os() {
	CONQUE_OS_RELEASE="$(fixture "os-release/$1")"
	export CONQUE_OS_RELEASE
}

@test "os-release fields are read without quotes" {
	use_os fedora
	run conque_os_field PRETTY_NAME
	[ "$output" = "Fedora Linux 44 (Workstation Edition)" ]
}

@test "single-quoted os-release values are unquoted" {
	use_os endeavouros
	run conque_os_field NAME
	[ "$output" = "EndeavourOS" ]
}

@test "missing os-release gives empty fields" {
	export CONQUE_OS_RELEASE="$BATS_TEST_TMPDIR/none"
	run conque_os_field ID
	[ "$status" -eq 0 ]
	[ -z "$output" ]
}

@test "Fedora uses the dnf adapter" {
	use_os fedora
	run conque_detect_adapter
	[ "$output" = "dnf" ]
}

@test "Debian and Ubuntu use the apt adapter" {
	use_os debian
	[ "$(conque_detect_adapter)" = "apt" ]
	use_os ubuntu
	[ "$(conque_detect_adapter)" = "apt" ]
}

@test "Linux Mint uses the apt adapter through ID_LIKE" {
	use_os linuxmint
	[ "$(conque_os_field ID)" = "linuxmint" ]
	[ "$(conque_detect_adapter)" = "apt" ]
}

@test "Arch and its derivatives use the pacman adapter" {
	use_os arch
	[ "$(conque_detect_adapter)" = "pacman" ]
	use_os endeavouros
	[ "$(conque_detect_adapter)" = "pacman" ]
}

@test "unknown distribution has no adapter" {
	use_os gentoo
	run conque_detect_adapter
	[ "$status" -eq 1 ]
}

@test "NixOS is recognised" {
	use_os nixos
	conque_is_nixos
	use_os fedora
	refute conque_is_nixos
}

@test "architecture names are normalised" {
	CONQUE_MACHINE=amd64 run conque_arch
	[ "$output" = "x86_64" ]
	CONQUE_MACHINE=arm64 run conque_arch
	[ "$output" = "aarch64" ]
	CONQUE_MACHINE=riscv64 run conque_arch
	[ "$status" -eq 1 ]
}

@test "an adapter registered later is found through ID_LIKE" {
	conque_register_adapter fakepm somethingelse
	printf 'ID=child\nID_LIKE=somethingelse\n' >"$BATS_TEST_TMPDIR/os"
	CONQUE_OS_RELEASE="$BATS_TEST_TMPDIR/os" run conque_detect_adapter
	[ "$output" = "fakepm" ]
}
