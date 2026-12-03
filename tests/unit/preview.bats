#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Theme previews rendered by the core, with a fake Starship that behaves like
# the real one: it reads its config, writes a log under $HOME/.cache and
# prints coloured prompts.

setup() {
	load ../helpers
	load_core
	STARSHIP="$BATS_TEST_TMPDIR/starship"
	cat >"$STARSHIP" <<'FAKE'
#!/usr/bin/env bash
case "$1" in
preset) printf 'format = "$directory$git_branch$character"\n# preset %s\n' "$2" ;;
prompt)
	mkdir -p "$HOME/.cache/starship" && echo log >"$HOME/.cache/starship/session.log"
	preset="$(sed -n 's/^# preset //p' "$STARSHIP_CONFIG")"
	if [[ " $* " == *" --right "* ]]; then
		printf '\033[33mtook 4s\033[0m \033[31m%s\033[0m' "$(sed -n 's/.*--status=\([0-9]*\).*/\1/p' <<<"$*")"
	else
		printf '\n\033[34m%s\033[0m on %s (%s)\n\033[32m>\033[0m ' "${PWD##*/}" "$(git branch --show-current)" "$preset"
	fi
	;;
esac
FAKE
	chmod +x "$STARSHIP"
}

@test "every theme has a non-empty preview, and nothing is written to HOME" {
	before="$(find "$HOME" -printf '%P %s\n' | sort)"
	for theme in $(conque_theme_ids); do
		run conque_theme_preview "$theme" "$STARSHIP" 80
		[ "$status" -eq 0 ]
		[[ "$output" == *"my-project"*" on main ("*")"* ]]
	done
	[ "$(find "$HOME" -printf '%P %s\n' | sort)" = "$before" ]
}

@test "the preview simulates a failed command that took 4.2 seconds" {
	run conque_theme_preview plain "$STARSHIP" 80
	[[ "$output" == *"took 4s"*"1"* ]]
}

@test "the right prompt is aligned on the last line at the terminal width" {
	run conque_theme_preview minimal "$STARSHIP" 60
	# shellcheck disable=SC2001 # a regular expression, not a glob pattern
	last="$(sed 's/\x1b\[[0-9;]*m//g' <<<"${lines[-1]}")"
	[ "${#last}" -eq 60 ]
	[[ "$last" == ">"*"took 4s 1" ]]
}

@test "the preview uses the theme's real Starship preset" {
	run conque_theme_preview gruvbox-rainbow "$STARSHIP" 80
	[[ "$output" == *"(gruvbox-rainbow)"* ]]
	run conque_theme_preview minimal "$STARSHIP" 80
	[[ "$output" == *"(nerd-font-symbols)"* ]]
}

@test "the temporary repository is removed" {
	tmpdir="$BATS_TEST_TMPDIR/tmp"
	mkdir -p "$tmpdir"
	TMPDIR="$tmpdir" conque_theme_preview plain "$STARSHIP" 80 >/dev/null
	[ -z "$(ls -A "$tmpdir")" ]
}

@test "the empty line Starship prints first is removed" {
	run conque_theme_preview plain "$STARSHIP" 80
	[[ "${lines[0]}" == *"my-project"* ]]
}

@test "the preview never touches another repository, even from a git hook" {
	outer="$BATS_TEST_TMPDIR/outer"
	git -c init.defaultBranch=main init -q "$outer"
	GIT_DIR="$outer/.git" GIT_INDEX_FILE="$outer/.git/index" GIT_WORK_TREE="$outer" \
		run conque_theme_preview plain "$STARSHIP" 80
	[ "$status" -eq 0 ]
	# shellcheck disable=SC2001 # a regular expression, not a glob pattern
	[[ "$(sed 's/\x1b\[[0-9;]*m//g' <<<"$output")" == *"my-project on main"* ]]
	[ -z "$(git -C "$outer" ls-files)" ]
	refute git -C "$outer" rev-parse -q --verify HEAD
}
