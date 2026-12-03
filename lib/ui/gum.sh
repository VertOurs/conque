# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Interactive menus with gum. This is the only file allowed to call gum.
# Nothing is written before the user confirms the summary: gum itself runs from
# a temporary directory that is deleted on exit.

UI_GUM=""
UI_GUM_DIR=""
# Process that created each temporary directory. The cleanup runs on exit, and
# an EXIT trap set in a subshell (a menu read with $(...)) must not delete what
# its parent still uses.
UI_GUM_OWNER=""
# Status of a menu when gum itself could not run, as opposed to a cancel (1, 130).
readonly UI_GUM_BROKEN=2

ui_has_tty() { [[ -t 0 && -t 1 ]]; }

ui_gum_cleanup() {
	if [[ -n "$UI_GUM_DIR" && "$UI_GUM_OWNER" == "$BASHPID" ]]; then
		rm -rf "$UI_GUM_DIR"
	fi
	if [[ -n "${UI_STARSHIP_DIR:-}" && "${UI_STARSHIP_OWNER:-}" == "$BASHPID" ]]; then
		rm -rf "$UI_STARSHIP_DIR"
	fi
	return 0
}

# Asks a yes/no question without gum, for steps that happen before gum exists.
ui_plain_confirm() { # message
	local answer
	printf '%s %s ' "$1" "$(msg ui.plain_confirm_hint)" >&2
	read -r answer || return 1
	# y, yes, o, oui: both languages are accepted whatever the locale.
	[[ "$answer" =~ ^[YyOo] ]]
}

# Makes sure the download tools exist, then fetches the pinned gum into a temp dir.
ui_gum_ensure() {
	[[ -n "$UI_GUM" ]] && return 0
	local adapter
	# A previous install keeps the pinned gum: no download, works offline.
	if conque_binary_current gum "$(ui_gum_kept_dir)"; then
		UI_GUM="$(ui_gum_kept_dir)/gum"
		return 0
	fi
	if ! command -v curl >/dev/null || ! command -v tar >/dev/null || ! command -v gzip >/dev/null; then
		adapter="$(conque_preflight)"
		ui_plain_confirm "$(msg ui.bootstrap_confirm)" || conque_die "$(msg ui.cancelled)"
		conque_ensure_requirements "$adapter"
	fi
	UI_GUM_DIR="$(mktemp -d)"
	UI_GUM_OWNER="$BASHPID"
	trap ui_gum_cleanup EXIT
	conque_install_binary gum "$UI_GUM_DIR"
	UI_GUM="$UI_GUM_DIR/gum"
}

# Runs gum. When gum cannot run at all (missing or not executable: 126, 127),
# prints an error and returns UI_GUM_BROKEN, so that the caller does not take
# it for a cancelled menu.
ui_gum() {
	local status=0
	"$UI_GUM" "$@" || status=$?
	if ((status == 126 || status == 127)); then
		conque_error "$(msg error.gum_failed "$UI_GUM")"
		return "$UI_GUM_BROKEN"
	fi
	return "$status"
}

# Where a successful interactive install keeps gum, outside the user's PATH,
# so that the menus of the next run work without network.
ui_gum_kept_dir() { printf '%s/tools\n' "$(conque_home)"; }

# Called after a successful install: copies the verified gum of this run.
ui_gum_keep() {
	local dir entry
	[[ -n "$UI_GUM_DIR" && -x "$UI_GUM_DIR/gum" ]] || return 0
	dir="$(ui_gum_kept_dir)"
	entry="$(conque_binary_entry gum)" || return 0
	mkdir -p "$dir"
	install -m 0755 "$UI_GUM_DIR/gum" "$dir/gum"
	cut -f2 <<<"$entry" >"$dir/.gum.sha256"
}

# Single choice. Arguments are "label|value" pairs; prints the chosen value.
ui_choose() { # header options...
	local header="$1"
	shift
	ui_gum choose --header "$header" --label-delimiter '|' "$@"
}

ui_choose_pack() {
	local pack
	local -a options=()
	for pack in essential comfort full; do
		options+=("$(msg "pack.$pack")|$pack")
	done
	ui_choose "$(msg ui.pack_header)" "${options[@]}"
}

# Multiple choice of extensions, each with its one-line explanation.
ui_choose_extensions() {
	local id
	local -a options=() selected=()
	while IFS= read -r id; do
		options+=("$id: $(msg "ext.$id")|$id")
	done < <(conque_extension_ids)
	# Preselected: the installed extensions on a rerun, else the default pack.
	local -a current=()
	mapfile -t current < <(conque_installed_extensions)
	((${#current[@]})) || mapfile -t current < <(conque_pack_extensions "$CONQUE_DEFAULT_PACK")
	for id in "${current[@]}"; do
		selected+=("$id: $(msg "ext.$id")")
	done
	local IFS=','
	ui_gum choose --no-limit --header "$(msg ui.extensions_header)" \
		--label-delimiter '|' --selected "${selected[*]}" "${options[@]}"
}

# The current theme (installed one, else the default) is preselected.
ui_choose_theme() {
	local theme current
	local -a options=()
	current="$(ui_default_theme)"
	while IFS= read -r theme; do
		options+=("$theme: $(msg "theme.$theme")|$theme")
	done < <(conque_theme_ids)
	ui_gum choose --header "$(msg ui.theme_header)" --label-delimiter '|' \
		--selected "$current: $(msg "theme.$current")" "${options[@]}"
}

# Gallery, menu, then the chosen theme again with "Keep this theme?". Prints
# the kept theme; fails when the user cancels.
ui_pick_theme() {
	local theme keep
	ui_show_gallery >&2
	while :; do
		theme="$(ui_choose_theme)" || return $?
		[[ -n "$theme" ]] || return 1
		ui_show_theme "$theme" >&2
		keep="$(ui_choose "$(msg ui.keep_theme)" "$(msg ui.yes)|keep" "$(msg ui.review_list)|review")" || return $?
		case "$keep" in
		keep) break ;;
		review) ui_show_gallery >&2 ;;
		*) return 1 ;;
		esac
	done
	printf '%s\n' "$theme"
}

# Prints the summary shown before confirmation.
ui_summary() { # theme ids...
	local theme="$1"
	shift
	msg ui.summary_extensions "$*"
	printf '\n'
	msg ui.summary_theme "$theme"
	printf '\n\n'
	msg ui.summary_changes
	printf '\n'
}

# Fills UI_PACK, UI_EXTENSIONS and UI_THEME from the menus, then asks for confirmation.
# Returns non-zero when the user cancels (gum exits with 1 on Esc and 130 on
# Ctrl+C, and prints nothing) and UI_GUM_BROKEN when gum could not run. Every
# answer is checked explicitly, because this function runs in a condition,
# where `set -e` does not apply.
ui_interactive_plan() {
	local mode extensions pack theme
	ui_gum_ensure
	ui_gum style --bold --padding "1 2" --border rounded "$(msg ui.welcome)" || return $?
	if [[ -z "$UI_PACK" && -z "$UI_EXTENSIONS" ]]; then
		local -a modes=()
		# On a rerun, the first choice keeps the installed extensions.
		if [[ -n "$(conque_installed_extensions)" ]]; then
			modes+=("$(msg ui.mode_keep)|keep")
		fi
		modes+=("$(msg ui.mode_pack)|pack" "$(msg ui.mode_custom)|custom")
		mode="$(ui_choose "$(msg ui.mode_header)" "${modes[@]}")" || return $?
		case "$mode" in
		keep) ;;
		custom)
			extensions="$(ui_choose_extensions)" || return $?
			[[ -n "$extensions" ]] || return 1
			UI_EXTENSIONS="${extensions//$'\n'/,}"
			;;
		pack)
			pack="$(ui_choose_pack)" || return $?
			[[ -n "$pack" ]] || return 1
			UI_PACK="$pack"
			;;
		*) return 1 ;;
		esac
	fi
	if [[ -z "$UI_THEME" ]]; then
		# In this shell, not in the subshell of the menu: the temporary
		# Starship must outlive it, and its cleanup belongs to this process.
		ui_starship_ensure
		theme="$(ui_pick_theme)" || return $?
		[[ -n "$theme" ]] || return 1
		UI_THEME="$theme"
	fi
	local -a resolved
	mapfile -t resolved < <(ui_plan_extensions)
	ui_gum style --padding "1 2" --border normal "$(ui_summary "$UI_THEME" "${resolved[@]}")" || return $?
	ui_gum confirm "$(msg ui.confirm)" --affirmative "$(msg ui.yes)" --negative "$(msg ui.no)"
}

ui_interactive_uninstall_confirm() {
	ui_gum_ensure
	ui_gum confirm "$(msg ui.uninstall_confirm)" --affirmative "$(msg ui.yes)" --negative "$(msg ui.no)"
}
