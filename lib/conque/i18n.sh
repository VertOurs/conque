# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Message catalogs. English is the reference and the fallback; see docs/adr/0001.

declare -gA CONQUE_MESSAGES=()

# Picks the interface language from the locale variables, English by default.
conque_detect_lang() {
	local locale="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
	case "$locale" in
	fr | fr_* | fr-* | fr.*) printf 'fr\n' ;;
	*) printf 'en\n' ;;
	esac
}

# Loads the English catalog, then overlays the requested language.
conque_i18n_load() {
	local lang="${1:-$(conque_detect_lang)}" key
	local dir
	dir="$(conque_root)/share/i18n"
	# shellcheck source=share/i18n/en.sh
	source "$dir/en.sh"
	CONQUE_MESSAGES=()
	for key in "${!CONQUE_I18N_EN[@]}"; do
		CONQUE_MESSAGES[$key]="${CONQUE_I18N_EN[$key]}"
	done
	if [[ "$lang" == "fr" ]]; then
		# shellcheck source=share/i18n/fr.sh
		source "$dir/fr.sh"
		for key in "${!CONQUE_I18N_FR[@]}"; do
			CONQUE_MESSAGES[$key]="${CONQUE_I18N_FR[$key]}"
		done
	fi
}

# Prints a translated message. Extra arguments fill printf placeholders.
msg() {
	local key="$1"
	shift
	local format="${CONQUE_MESSAGES[$key]:-$key}"
	# shellcheck disable=SC2059 # the catalog entry is the format string
	printf -- "$format" "$@"
}
