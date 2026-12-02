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
		! conque_pack_extensions "$pack" | grep -qx zsh-abbr
	done
	run conque_resolve_extensions zsh-abbr
	[ "$output" = "zsh-abbr" ]
}

@test "unknown pack is rejected" {
	run conque_pack_extensions huge
	[ "$status" -eq 1 ]
	! conque_is_pack huge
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
	[ "$(conque_theme_preset icons)" = "nerd-font-symbols" ]
	[ "$(conque_theme_preset brackets)" = "bracketed-segments" ]
	[ "$(conque_theme_preset plain)" = "plain-text-symbols" ]
	conque_theme_needs_font icons
	! conque_theme_needs_font plain
	! conque_is_theme neon
}
