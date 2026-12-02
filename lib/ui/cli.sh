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

# Prints the resolved extension list of the plan, one per line.
ui_plan_extensions() {
	local -a ids
	local unknown
	if [[ -n "$UI_EXTENSIONS" ]]; then
		IFS=',' read -r -a ids <<<"$UI_EXTENSIONS"
	else
		mapfile -t ids < <(conque_pack_extensions "${UI_PACK:-$CONQUE_DEFAULT_PACK}")
	fi
	if ! unknown="$(conque_resolve_extensions "${ids[@]}")"; then
		conque_die "$(msg error.unknown_extension "$unknown")"
	fi
	printf '%s\n' "$unknown"
}

ui_install() {
	ui_parse_install_options "$@"
	if ((! UI_YES)); then
		ui_has_tty || conque_die "$(msg error.needs_yes)"
		# Refuse unsupported systems before asking any question.
		conque_preflight >/dev/null
		if ! ui_interactive_plan; then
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
	if ((! yes)) && conque_is_installed && ui_has_tty; then
		if ! ui_interactive_uninstall_confirm; then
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
	uninstall) ui_uninstall "$@" ;;
	*) conque_die "$(msg error.unknown_command "$command")" ;;
	esac
}
