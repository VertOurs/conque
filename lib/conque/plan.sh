# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Dry run: describes what an install would do. Nothing here writes a file,
# downloads anything or asks for root access (docs/adr/0006).

# One line of the plan, on stdout.
conque_plan_line() { # key args...
	msg "$@"
	printf '\n'
}

# Base packages that would be installed, with the root access they need.
conque_plan_packages() { # adapter
	local adapter="$1" name
	local -a generic packages=()
	mapfile -t generic < <(conque_missing_requirements)
	if ((! ${#generic[@]})); then
		conque_plan_line plan.packages_none
		return 0
	fi
	for name in "${generic[@]}"; do
		packages+=("$("conque_pkg_${adapter}_package" "$name")")
	done
	conque_plan_line plan.packages "${packages[*]}"
}

# The backup is taken once: says whether this run would take it.
conque_plan_backup() {
	local zshrc
	zshrc="$(conque_zshrc_path)"
	if conque_has_backup; then
		conque_plan_line plan.backup_kept "$(conque_state_dir)"
	elif [[ -e "$zshrc" || -L "$zshrc" ]]; then
		conque_plan_line plan.backup "$zshrc" "$(conque_state_dir)"
	else
		conque_plan_line plan.backup_absent "$zshrc"
	fi
}

# One line per command line tool: Starship always, then the selected ones;
# then the installed tools that are no longer selected.
conque_plan_binaries() { # ids...
	local bin_dir id name
	local -a names=(starship)
	bin_dir="$(conque_bin_dir)"
	while IFS= read -r id; do
		[[ "$(conque_extension_field "$id" kind)" == "bin" ]] || continue
		if conque_contains "$id" "$@"; then
			names+=("$(conque_extension_field "$id" source)")
		elif [[ -e "$bin_dir/$id" ]]; then
			conque_plan_line plan.binary_removed "$id"
		fi
	done < <(conque_extension_ids)
	for name in "${names[@]}"; do
		conque_plan_binary "$name" "$bin_dir"
	done
}

conque_plan_binary() { # name bin_dir
	local name="$1" entry version
	entry="$(conque_binary_entry "$name")" || entry=""
	version="$(cut -f1 <<<"$entry")"
	if conque_binary_current "$name" "$2"; then
		conque_plan_line plan.binary_current "$name" "$version"
	else
		conque_plan_line plan.binary "$name" "$version" "$(cut -f3 <<<"$entry")"
	fi
}

# One line per zsh plugin, with its pinned commit.
conque_plan_plugins() { # ids...
	local id kind
	for id in "$@"; do
		kind="$(conque_extension_field "$id" kind)"
		[[ "$kind" == "plugin" || "$kind" == "fpath" ]] || continue
		conque_plan_line plan.plugin "$(conque_extension_field "$id" source)" \
			"$(conque_extension_field "$id" version)" "$(conque_extension_field "$id" pin)"
	done
}

# The font is looked up by the digest recorded at its install: fc-list could
# write a font cache, and a dry run writes nothing.
conque_plan_font() { # theme
	local entry
	if ! conque_theme_needs_font "$1"; then
		conque_plan_line plan.font_none
		return 0
	fi
	entry="$(conque_binary_entry nerd-font)"
	if [[ "$(cat "$(conque_font_dir)/.conque-font.sha256" 2>/dev/null)" == "$(cut -f2 <<<"$entry")" ]]; then
		conque_plan_line plan.font_current
	else
		conque_plan_line plan.font "$(cut -f1 <<<"$entry")" "$(conque_font_dir)"
	fi
}

conque_plan_files() {
	local zshrc
	zshrc="$(conque_zshrc_path)"
	conque_plan_line plan.files "$zshrc" "$(conque_home)"
	if [[ -f "$(conque_state_dir)/install.tsv" ]] && conque_zshrc_was_edited; then
		conque_plan_line plan.zshrc_edited "$zshrc"
	fi
}

conque_plan_login_shell() {
	local zsh_path current
	zsh_path="$(conque_zsh_path 2>/dev/null || true)"
	current="$(conque_login_shell)"
	if [[ -n "$zsh_path" && "$current" == "$zsh_path" ]]; then
		conque_plan_line plan.login_shell_kept "$current"
	else
		conque_plan_line plan.login_shell "$current" "${zsh_path:-zsh}"
	fi
}

# Says whether the install would need root access, and for what.
conque_plan_root() {
	local zsh_path
	if conque_is_root; then
		conque_plan_line plan.root_is_root "$HOME"
		return 0
	fi
	zsh_path="$(conque_zsh_path 2>/dev/null || true)"
	if [[ -z "$(conque_missing_requirements)" && -n "$zsh_path" && "$(conque_login_shell)" == "$zsh_path" ]]; then
		conque_plan_line plan.root_none
	else
		conque_plan_line plan.root_needed
	fi
}

# Main dry run entry point. Same arguments as conque_install, same refusals
# (NixOS, architecture, distribution), then one line per step on stdout.
conque_install_plan() { # theme ids...
	local theme="$1" adapter
	shift
	# The refusal is already printed by the preflight.
	adapter="$(conque_preflight)" || conque_abort
	conque_plan_line plan.header
	conque_plan_line plan.system "$(conque_os_field PRETTY_NAME)" "$adapter"
	conque_plan_packages "$adapter"
	conque_plan_root
	conque_plan_backup
	conque_plan_binaries "$@"
	conque_plan_plugins "$@"
	conque_plan_line plan.theme "$theme" "$(conque_theme_preset "$theme")"
	conque_plan_font "$theme"
	conque_plan_files
	conque_plan_login_shell
	conque_plan_line plan.footer
}
