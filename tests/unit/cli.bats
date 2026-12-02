#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	export HOME="$BATS_TEST_TMPDIR/home"
	mkdir -p "$HOME"
	export LANG=C
	unset LC_ALL LC_MESSAGES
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
