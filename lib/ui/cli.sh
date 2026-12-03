# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Command line interface: argument parsing, plan building and dispatch to the core.

# Install plan, filled from options (and later from the interactive menus).
UI_PACK=""
UI_EXTENSIONS=""
UI_THEME=""
UI_YES=0
UI_PREVIEW_ONLY=0
UI_DRY_RUN=0

ui_usage() {
	msg cli.usage
	printf '\n'
}

ui_need_value() { # option value
	[[ -n "${2:-}" && "$2" != -* ]] || conque_die "$(msg error.missing_value "$1")"
}

ui_parse_install_options() {
	while (($#)); do
		case "$1" in
		--pack)
			ui_need_value "$1" "${2:-}"
			UI_PACK="$2"
			shift 2
			;;
		--extensions)
			ui_need_value "$1" "${2:-}"
			UI_EXTENSIONS="$2"
			shift 2
			;;
		--theme)
			ui_need_value "$1" "${2:-}"
			UI_THEME="$2"
			shift 2
			;;
		-y | --yes)
			UI_YES=1
			shift
			;;
		--preview-themes)
			UI_PREVIEW_ONLY=1
			shift
			;;
		-n | --dry-run)
			UI_DRY_RUN=1
			shift
			;;
		-h | --help)
			ui_usage
			exit 0
			;;
		*) conque_die "$(msg error.unknown_option "$1")" ;;
		esac
	done
	if [[ -n "$UI_PACK" && -n "$UI_EXTENSIONS" ]]; then
		conque_die "$(msg error.pack_and_extensions)"
	fi
	if [[ -n "$UI_PACK" ]] && ! conque_is_pack "$UI_PACK"; then
		conque_die "$(msg error.unknown_pack "$UI_PACK")"
	fi
	if [[ -n "$UI_THEME" ]]; then
		ui_resolve_theme_option
	fi
}

# --theme accepts the former ids icons and brackets, with a warning.
ui_resolve_theme_option() {
	local theme
	theme="$(conque_theme_canonical "$UI_THEME")" || conque_die "$(msg error.unknown_theme "$UI_THEME")"
	if [[ "$theme" != "$UI_THEME" ]]; then
		conque_warn "$(msg warn.theme_renamed "$UI_THEME" "$theme")"
		UI_THEME="$theme"
	fi
}

# Theme used without a --theme option: the installed one (a rerun keeps it,
# former ids becoming their new theme), else the default.
ui_default_theme() {
	local theme
	theme="$(conque_installed_theme)"
	printf '%s\n' "${theme:-$CONQUE_DEFAULT_THEME}"
}

# Pinned Starship used by the theme previews: the installed one if it is the
# pinned version, else a verified download into a temporary directory, deleted
# on exit (see ui_gum_cleanup).
UI_STARSHIP=""
UI_STARSHIP_DIR=""
# shellcheck disable=SC2034 # read by ui_gum_cleanup, with the owner of the gum directory
UI_STARSHIP_OWNER=""
ui_starship_ensure() {
	[[ -n "$UI_STARSHIP" ]] && return 0
	if conque_binary_current starship "$(conque_bin_dir)"; then
		UI_STARSHIP="$(conque_bin_dir)/starship"
		return 0
	fi
	UI_STARSHIP_DIR="$(mktemp -d)"
	# shellcheck disable=SC2034 # read by ui_gum_cleanup
	UI_STARSHIP_OWNER="$BASHPID"
	trap ui_gum_cleanup EXIT
	conque_install_binary starship "$UI_STARSHIP_DIR"
	UI_STARSHIP="$UI_STARSHIP_DIR/starship"
}

ui_term_width() {
	local width
	width="$(tput cols 2>/dev/null)" || width=""
	printf '%s\n' "${width:-${COLUMNS:-80}}"
}

# One theme: its name, its sentence and its real prompt.
ui_show_theme() { # theme
	# Bold name on a terminal only, and never with NO_COLOR (https://no-color.org).
	if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
		printf '\n\033[1m%s\033[0m  %s\n' "$1" "$(msg "theme.$1")"
	else
		printf '\n%s  %s\n' "$1" "$(msg "theme.$1")"
	fi
	conque_theme_preview "$1" "$UI_STARSHIP" "$(ui_term_width)"
}

# Every theme, in menu order, after a note about the font.
ui_show_gallery() {
	local theme
	ui_starship_ensure
	printf '%s\n' "$(msg ui.gallery_font_hint)"
	while IFS= read -r theme; do
		ui_show_theme "$theme"
	done < <(conque_theme_ids)
	printf '\n'
}

# Prints the resolved extension list of the plan, one per line.
ui_plan_extensions() {
	local -a ids
	local unknown
	if [[ -n "$UI_EXTENSIONS" ]]; then
		IFS=',' read -r -a ids <<<"$UI_EXTENSIONS"
	elif [[ -n "$UI_PACK" ]]; then
		mapfile -t ids < <(conque_pack_extensions "$UI_PACK")
	else
		# No choice given: a rerun keeps the installed extensions, like the
		# theme; a first install takes the default pack.
		mapfile -t ids < <(conque_installed_extensions)
		((${#ids[@]})) || mapfile -t ids < <(conque_pack_extensions "$CONQUE_DEFAULT_PACK")
	fi
	if ! unknown="$(conque_resolve_extensions "${ids[@]}")"; then
		conque_die "$(msg error.unknown_extension "$unknown")"
	fi
	printf '%s\n' "$unknown"
}

# --preview-themes: the gallery only. Nothing is installed or written; the
# pinned Starship, if not installed, goes to a temporary directory.
ui_preview_themes() {
	ui_show_gallery
}

ui_install() {
	ui_parse_install_options "$@"
	if ((UI_PREVIEW_ONLY)); then
		ui_preview_themes
		return 0
	fi
	# --dry-run asks nothing and writes nothing, not even a log: the plan comes
	# from the options, else from the current install, else from the defaults.
	if ((UI_DRY_RUN)); then
		local -a planned
		mapfile -t planned < <(ui_plan_extensions)
		((${#planned[@]})) || exit 1
		conque_install_plan "${UI_THEME:-$(ui_default_theme)}" "${planned[@]}"
		return 0
	fi
	if ((! UI_YES)); then
		ui_has_tty || conque_die "$(msg error.needs_yes)"
		# Refuse unsupported systems before asking any question.
		conque_preflight >/dev/null
		local status=0
		ui_interactive_plan || status=$?
		# gum could not run: an error already printed, not a cancellation.
		((status != UI_GUM_BROKEN)) || conque_abort
		if ((status)); then
			conque_info "$(msg ui.cancelled)"
			return 0
		fi
	fi
	local -a extensions
	mapfile -t extensions < <(ui_plan_extensions)
	((${#extensions[@]})) || exit 1
	conque_run_logged install conque_install "${UI_THEME:-$(ui_default_theme)}" "${extensions[@]}"
	ui_gum_keep
}

ui_uninstall() {
	local yes=0
	while (($#)); do
		case "$1" in
		-y | --yes)
			yes=1
			shift
			;;
		-h | --help)
			ui_usage
			exit 0
			;;
		*) conque_die "$(msg error.unknown_option "$1")" ;;
		esac
	done
	if ((! yes)) && conque_is_installed; then
		# Like install: nothing is removed without an answer or --yes.
		ui_has_tty || conque_die "$(msg error.uninstall_needs_yes)"
		local status=0
		ui_interactive_uninstall_confirm || status=$?
		((status != UI_GUM_BROKEN)) || conque_abort
		if ((status)); then
			conque_info "$(msg ui.cancelled)"
			return 0
		fi
	fi
	conque_run_logged uninstall conque_uninstall
}

ui_main() {
	local command="${1:-}"
	(($#)) && shift
	case "$command" in
	"" | -h | --help | help) ui_usage ;;
	version | --version) printf 'conque %s\n' "$CONQUE_VERSION" ;;
	install) ui_install "$@" ;;
	--preview-themes) ui_preview_themes ;;
	uninstall) ui_uninstall "$@" ;;
	*) conque_die "$(msg error.unknown_command "$command")" ;;
	esac
}
