# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Command line interface: argument parsing and dispatch to the core.

ui_main() {
	local command="${1:-}"
	case "$command" in
	"" | -h | --help | help) msg cli.usage && printf '\n' ;;
	version | --version) printf 'conque %s\n' "$CONQUE_VERSION" ;;
	*) conque_die "$(msg error.unknown_command "$command")" ;;
	esac
}
