#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# The shared zsh configuration, sourced by a real zsh with a compinit that
# records how it is called.

setup() {
	load ../helpers
	command -v zsh >/dev/null || skip "zsh is not installed"
	export HOME="$BATS_TEST_TMPDIR/home"
	export XDG_CACHE_HOME="$HOME/.cache"
	unset ZDOTDIR
	mkdir -p "$HOME"
	DUMP="$XDG_CACHE_HOME/zsh/zcompdump"
	export COMPINIT_LOG="$BATS_TEST_TMPDIR/compinit.log"
	export CONQUE_PLUGINS_PRE="$BATS_TEST_TMPDIR/plugins-pre.zsh"
}

# Starts zsh with zshrc.zsh; prints the arguments compinit received.
start_zsh() {
	: >"$COMPINIT_LOG"
	# shellcheck disable=SC2016 # zsh code
	zsh -f -i -c '
		compinit() { print -r -- "$*" >>$COMPINIT_LOG }
		PATH=/usr/bin:/bin
		source "$1"' zsh "$CONQUE_ROOT/share/zsh/zshrc.zsh" </dev/null >/dev/null 2>&1 || true
	cat "$COMPINIT_LOG"
}

@test "the first start runs the full compinit and marks the dump" {
	run start_zsh
	[ "$output" = "-d $DUMP" ]
	[ -e "$DUMP" ]
}

@test "a recent dump is loaded without the full check" {
	start_zsh
	run start_zsh
	[ "$output" = "-C -d $DUMP" ]
}

@test "a dump older than 24 hours is checked again" {
	start_zsh
	touch -d '25 hours ago' "$DUMP"
	run start_zsh
	[ "$output" = "-d $DUMP" ]
	run start_zsh
	[ "$output" = "-C -d $DUMP" ]
}

@test "a plugin list newer than the dump (conque install) forces the full check" {
	start_zsh
	touch -d '1 hour ago' "$DUMP"
	touch "$CONQUE_PLUGINS_PRE"
	run start_zsh
	[ "$output" = "-d $DUMP" ]
}
