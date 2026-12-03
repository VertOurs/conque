#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
}

@test "packs are cumulative" {
	essential="$(conque_pack_extensions essential | sort | tr '\n' ' ')"
	comfort="$(conque_pack_extensions comfort | sort | tr '\n' ' ')"
	full="$(conque_pack_extensions full | sort | tr '\n' ' ')"
	[ "$essential" = "zsh-autosuggestions zsh-completions zsh-history-substring-search zsh-syntax-highlighting " ]
	[ "$comfort" = "fzf fzf-tab zoxide zsh-autosuggestions zsh-completions zsh-history-substring-search zsh-syntax-highlighting " ]
	[ "$(conque_pack_extensions full | wc -l)" -eq 9 ]
	[[ "$full" == *"bat eza fzf"* ]]
}

@test "zsh-abbr is offered only one by one, never in a pack" {
	[ "$(conque_extension_field zsh-abbr pack)" = "individual" ]
	for pack in essential comfort full; do
		[ -z "$(conque_pack_extensions "$pack" | grep -x zsh-abbr || true)" ]
	done
	run conque_resolve_extensions zsh-abbr
	[ "$output" = "zsh-abbr" ]
}

@test "unknown pack is rejected" {
	run conque_pack_extensions huge
	[ "$status" -eq 1 ]
	refute conque_is_pack huge
}

@test "dependencies are added and load order is kept" {
	run conque_resolve_extensions zsh-syntax-highlighting fzf-tab
	[ "$status" -eq 0 ]
	[ "$(echo "$output" | tr '\n' ' ')" = "fzf fzf-tab zsh-syntax-highlighting " ]
}

@test "unknown extension is reported" {
	run conque_resolve_extensions zsh-autosuggestions oh-my-zsh
	[ "$status" -eq 1 ]
	[ "$output" = "oh-my-zsh" ]
}

@test "every plugin is pinned to a full commit SHA" {
	while IFS= read -r id; do
		kind="$(conque_extension_field "$id" kind)"
		pin="$(conque_extension_field "$id" pin)"
		if [[ "$kind" == bin ]]; then
			[ "$pin" = "-" ]
		else
			[[ "$pin" =~ ^[0-9a-f]{40}$ ]]
		fi
	done < <(conque_extension_ids)
}

@test "every binary extension has a pinned download for both architectures" {
	while IFS= read -r id; do
		[[ "$(conque_extension_field "$id" kind)" == bin ]] || continue
		CONQUE_MACHINE=x86_64 run conque_binary_entry "$id"
		[ -n "$output" ]
		CONQUE_MACHINE=aarch64 run conque_binary_entry "$id"
		[ -n "$output" ]
	done < <(conque_extension_ids)
}

@test "themes map to Starship presets" {
	[ "$(conque_theme_preset tokyo-night)" = "tokyo-night" ]
	[ "$(conque_theme_preset minimal)" = "nerd-font-symbols" ]
	[ "$(conque_theme_preset plain)" = "plain-text-symbols" ]
	conque_theme_needs_font tokyo-night
	refute conque_theme_needs_font plain
	refute conque_is_theme neon
	[ "$CONQUE_DEFAULT_THEME" = "tokyo-night" ]
}

@test "the theme catalog is complete: seven themes in menu order" {
	[ "$(conque_theme_ids | tr '\n' ' ')" = "tokyo-night gruvbox-rainbow catppuccin-powerline pastel-powerline jetpack minimal plain " ]
}

@test "every theme uses a preset of the pinned Starship and says if it needs the font" {
	# tests/fixtures/starship-presets.txt: output of `starship preset --list` on 1.27.0.
	local id preset font
	while IFS=$'\t' read -r id preset font _; do
		grep -qxF "$preset" "$CONQUE_ROOT/tests/fixtures/starship-presets.txt"
		[[ "$font" == yes || "$font" == no ]]
	done < <(conque_table themes.tsv)
	grep -q "Starship $(conque_binary_entry starship | cut -f1)" "$CONQUE_ROOT/tests/fixtures/starship-presets.txt"
}

@test "icons and brackets become minimal, unknown themes are refused" {
	[ "$(conque_theme_canonical icons)" = "minimal" ]
	[ "$(conque_theme_canonical brackets)" = "minimal" ]
	[ "$(conque_theme_canonical jetpack)" = "jetpack" ]
	refute conque_theme_canonical neon
	conque_theme_is_former icons
	refute conque_theme_is_former minimal
	refute conque_is_theme icons
}
