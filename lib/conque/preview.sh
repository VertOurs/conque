# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Theme previews: the real prompt of a theme, rendered by the pinned Starship
# in a throwaway git repository, with a simulated failed command (exit code 1)
# that took 4.2 seconds. Everything happens in a temporary directory, used as
# HOME for git and Starship: nothing is written to the user's files.

readonly CONQUE_PREVIEW_STATUS=1
readonly CONQUE_PREVIEW_DURATION_MS=4200

# Visible width of a rendered line: ANSI colour sequences removed.
conque_visible_width() { # text
	local plain
	# shellcheck disable=SC2001 # a regular expression, not a glob pattern
	plain="$(sed 's/\x1b\[[0-9;]*m//g' <<<"$1")"
	printf '%s\n' "${#plain}"
}

# Prints the prompt of a theme as it would look in a terminal of the given
# width: the left prompt, with the right prompt aligned on its last line.
conque_theme_preview() { # theme starship_binary [width]
	local theme="$1" starship="$2" width="${3:-80}" tmp repo left right last pad
	tmp="$(mktemp -d)"
	repo="$tmp/my-project"
	mkdir -p "$repo" "$tmp/home"
	(
		# Run from inside another repository or a git hook, these would point
		# git to that repository.
		unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY
		export HOME="$tmp/home" GIT_CONFIG_NOSYSTEM=1
		cd "$repo"
		git -c init.defaultBranch=main init -q
		printf 'Conque preview\n' >README.md
		git add README.md
		git -c user.name=demo -c user.email=demo@example.invalid commit -q -m "first commit"
		# A modified file, so that git_status has something to show.
		printf 'one more line\n' >>README.md
	) >/dev/null 2>&1 || true
	conque_write_starship_config "$theme" "$starship" "$tmp/starship.toml"
	left="$(conque_preview_starship "$tmp" "$repo" "$starship" "$width")"
	# Starship starts with an empty line (add_newline): not needed here.
	while [[ "$left" == $'\n'* ]]; do
		left="${left#$'\n'}"
	done
	right="$(conque_preview_starship "$tmp" "$repo" "$starship" "$width" --right)"
	rm -rf "$tmp"
	if [[ -z "$right" ]]; then
		printf '%s\n' "$left"
		return 0
	fi
	last="${left##*$'\n'}"
	pad=$((width - $(conque_visible_width "$last") - $(conque_visible_width "$right")))
	((pad >= 1)) || pad=1
	if [[ "$left" == *$'\n'* ]]; then
		printf '%s\n' "${left%$'\n'*}"
	fi
	printf '%s%*s%s\n' "$last" "$pad" "" "$right"
}

conque_preview_starship() { # tmp repo starship width [--right]
	local tmp="$1" repo="$2" starship="$3" width="$4"
	shift 4
	(
		cd "$repo" || exit 1
		env -u STARSHIP_SHELL -u GIT_DIR -u GIT_INDEX_FILE -u GIT_WORK_TREE -u GIT_PREFIX \
			-u GIT_OBJECT_DIRECTORY HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" \
			STARSHIP_CONFIG="$tmp/starship.toml" STARSHIP_CACHE="$tmp/cache" \
			"$starship" prompt "$@" --terminal-width="$width" --status="$CONQUE_PREVIEW_STATUS" \
			--pipestatus="$CONQUE_PREVIEW_STATUS" --cmd-duration="$CONQUE_PREVIEW_DURATION_MS" \
			--jobs=0 2>/dev/null
	)
}
