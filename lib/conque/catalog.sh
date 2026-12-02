# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Extension, pack and theme catalogs, read from share/*.tsv.

# shellcheck disable=SC2034 # defaults read by the interface layer
readonly CONQUE_DEFAULT_PACK="essential"
# shellcheck disable=SC2034
readonly CONQUE_DEFAULT_THEME="tokyo-night"

# Prints the data lines of a share/ table, without comments.
conque_table() {
	grep -v -e '^#' -e '^[[:space:]]*$' "$(conque_root)/share/$1"
}

conque_pack_rank() {
	case "$1" in
	essential) printf '1\n' ;;
	comfort) printf '2\n' ;;
	full) printf '3\n' ;;
	*) return 1 ;;
	esac
}

conque_is_pack() { conque_pack_rank "$1" >/dev/null; }

# All extension ids, in load order.
conque_extension_ids() {
	conque_table extensions.tsv | cut -f1
}

conque_is_extension() {
	conque_extension_ids | grep -qxF -- "$1"
}

# Prints one column of an extension: pack, kind, source, version, pin or requires.
conque_extension_field() {
	local id="$1" field="$2" column
	case "$field" in
	pack) column=2 ;;
	kind) column=3 ;;
	source) column=4 ;;
	version) column=5 ;;
	pin) column=6 ;;
	requires) column=7 ;;
	*) return 1 ;;
	esac
	conque_table extensions.tsv | awk -F'\t' -v id="$id" -v c="$column" '$1 == id { print $c }'
}

# Extensions included in a pack (packs are cumulative), in load order.
conque_pack_extensions() {
	local rank
	rank="$(conque_pack_rank "$1")" || return 1
	conque_table extensions.tsv | while IFS=$'\t' read -r id pack _; do
		# "individual" extensions are never part of a pack.
		[[ "$pack" == individual ]] && continue
		if (($(conque_pack_rank "$pack") <= rank)); then
			printf '%s\n' "$id"
		fi
	done
}

# Validates a list of extension ids, adds their dependencies and prints them in load order.
# Fails on the first unknown id, printed on stdout.
conque_resolve_extensions() {
	local -a wanted=("$@")
	local id dep i
	for id in "${wanted[@]}"; do
		if ! conque_is_extension "$id"; then
			printf '%s\n' "$id"
			return 1
		fi
	done
	for ((i = 0; i < ${#wanted[@]}; i++)); do
		dep="$(conque_extension_field "${wanted[i]}" requires)"
		[[ "$dep" == "-" ]] && continue
		local -a deps
		IFS=',' read -r -a deps <<<"$dep"
		for dep in "${deps[@]}"; do
			conque_contains "$dep" "${wanted[@]}" || wanted+=("$dep")
		done
	done
	conque_extension_ids | while IFS= read -r id; do
		if conque_contains "$id" "${wanted[@]}"; then
			printf '%s\n' "$id"
		fi
	done
}

conque_theme_ids() {
	conque_table themes.tsv | cut -f1
}

conque_is_theme() {
	conque_theme_ids | grep -qxF -- "$1"
}

conque_theme_preset() {
	conque_table themes.tsv | awk -F'\t' -v id="$1" '$1 == id { print $2 }'
}

# Prints the current id of a theme id or of a former one (icons, brackets).
# Fails for an unknown id.
conque_theme_canonical() { # id
	conque_table themes.tsv | awk -F'\t' -v id="$1" '
		$1 == id { print $1; found = 1; exit }
		$4 != "-" { n = split($4, old, ","); for (i = 1; i <= n; i++) if (old[i] == id) { print $1; found = 1; exit } }
		END { exit !found }'
}

# True for a former theme id that now maps to another theme.
conque_theme_is_former() { # id
	! conque_is_theme "$1" && conque_theme_canonical "$1" >/dev/null
}

conque_theme_needs_font() {
	[[ "$(conque_table themes.tsv | awk -F'\t' -v id="$1" '$1 == id { print $3 }')" == "yes" ]]
}
