#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# The README demo is reproducible and shows no personal data.

setup() {
	load ../helpers
}

@test "the demo uses the official VHS image pinned by digest" {
	grep -qE '^readonly VHS_IMAGE="ghcr\.io/charmbracelet/vhs:v[0-9.]+@sha256:[0-9a-f]{64}"$' \
		"$CONQUE_ROOT/scripts/demo.sh"
}

@test "the demo runs as a neutral user on a neutral host" {
	grep -q -- '--hostname demo' "$CONQUE_ROOT/scripts/demo.sh"
	grep -q '^useradd --create-home --shell /bin/bash demo$' "$CONQUE_ROOT/docs/demo/record.sh"
	grep -q '^Type "su - demo" Enter$' "$CONQUE_ROOT/docs/demo/demo.tape"
}

@test "the demo installs with --yes and shows suggestions, Ctrl+R and Tab" {
	tape="$CONQUE_ROOT/docs/demo/demo.tape"
	grep -q 'conque install --yes' "$tape"
	grep -q '^Right$' "$tape"
	grep -q '^Ctrl+R$' "$tape"
	grep -q '^Tab$' "$tape"
	[ -s "$CONQUE_ROOT/docs/demo/demo.gif" ]
	grep -q '(docs/demo/demo.gif)' "$CONQUE_ROOT/README.md"
}
