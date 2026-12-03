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

@test "the README shows one picture per theme, recorded with the demo" {
	tape="$CONQUE_ROOT/docs/demo/themes.tape"
	grep -q '^Type "su - demo" Enter$' "$tape"
	grep -q 'vhs /src/docs/demo/themes.tape' "$CONQUE_ROOT/docs/demo/record.sh"
	# shellcheck disable=SC2013 # one theme id per line, without spaces
	for theme in $(awk -F '\t' '!/^#/ && NF { print $1 }' "$CONQUE_ROOT/share/themes.tsv"); do
		grep -q -- "--theme $theme " "$tape"
		grep -q "^Screenshot themes/$theme.png$" "$tape"
		[ -s "$CONQUE_ROOT/docs/demo/themes/$theme.png" ]
		grep -q "(docs/demo/themes/$theme.png)" "$CONQUE_ROOT/README.md"
	done
}

@test "the demo uses the default theme" {
	grep -q -- '--theme tokyo-night"$' "$CONQUE_ROOT/docs/demo/demo.tape"
}
