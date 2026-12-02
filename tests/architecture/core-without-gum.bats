#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# The core (lib/conque) must never call gum: only lib/ui may.

setup() {
	load ../helpers
}

@test "lib/conque never mentions gum" {
	run grep -rnw gum "$CONQUE_ROOT/lib/conque"
	echo "$output"
	[ "$status" -eq 1 ]
}

@test "lib/conque never sources the interface layer" {
	run grep -rnE 'lib/ui|ui_[a-z_]+' "$CONQUE_ROOT/lib/conque"
	echo "$output"
	[ "$status" -eq 1 ]
}

@test "gum is only called from lib/ui" {
	run bash -c "grep -rnw gum '$CONQUE_ROOT/bin' '$CONQUE_ROOT/lib' | grep -v -e '/lib/ui/' -e 'lib/ui/gum.sh'"
	echo "$output"
	[ -z "$output" ]
}
