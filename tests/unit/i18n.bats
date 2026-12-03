#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
}

@test "language defaults to English" {
	unset LANG
	run conque_detect_lang
	[ "$output" = "en" ]
}

@test "French is detected from LANG" {
	LANG=fr_FR.UTF-8 run conque_detect_lang
	[ "$output" = "fr" ]
}

@test "LC_ALL wins over LANG" {
	LANG=fr_FR.UTF-8 LC_ALL=en_US.UTF-8 run conque_detect_lang
	[ "$output" = "en" ]
}

@test "msg fills placeholders" {
	run msg error.unknown_command foo
	[ "$output" = "unknown command: foo (see conque --help)" ]
}

@test "French catalog is used when loaded" {
	conque_i18n_load fr
	run msg log.error
	[ "$output" = "erreur :" ]
}

@test "English and French catalogs have the same keys" {
	source "$CONQUE_ROOT/share/i18n/en.sh"
	source "$CONQUE_ROOT/share/i18n/fr.sh"
	en="$(printf '%s\n' "${!CONQUE_I18N_EN[@]}" | sort)"
	# shellcheck disable=SC2153 # assigned by share/i18n/fr.sh
	fr="$(printf '%s\n' "${!CONQUE_I18N_FR[@]}" | sort)"
	[ "$en" = "$fr" ]
}

@test "every msg key used in the code exists in the catalog" {
	source "$CONQUE_ROOT/share/i18n/en.sh"
	missing=0
	while IFS= read -r key; do
		if [[ -z "${CONQUE_I18N_EN[$key]+set}" ]]; then
			echo "missing key: $key"
			missing=1
		fi
	done < <(grep -rhoE '\bmsg [a-z_]+\.[a-z_.]+' "$CONQUE_ROOT/bin" "$CONQUE_ROOT/lib" | awk '{print $2}' | sort -u)
	[ "$missing" -eq 0 ]
}

@test "every install step has a name" {
	while IFS= read -r phase; do
		[ -n "${CONQUE_MESSAGES["phase.$phase"]:-}" ]
	done < <(grep -rhoE 'conque_step [a-z_]+' "$CONQUE_ROOT/lib/conque" | awk '{print $2}' | sort -u)
}

@test "every pack, extension and theme has a description" {
	for pack in essential comfort full; do
		[ -n "${CONQUE_MESSAGES["pack.$pack"]:-}" ]
	done
	while IFS= read -r id; do
		[ -n "${CONQUE_MESSAGES["ext.$id"]:-}" ]
	done < <(conque_extension_ids)
	while IFS= read -r id; do
		[ -n "${CONQUE_MESSAGES["theme.$id"]:-}" ]
	done < <(conque_theme_ids)
}

@test "extension descriptions have no comma (gum --selected is comma separated)" {
	for lang in en fr; do
		conque_i18n_load "$lang"
		while IFS= read -r id; do
			[[ "${CONQUE_MESSAGES["ext.$id"]}" != *,* ]]
		done < <(conque_extension_ids)
	done
}
