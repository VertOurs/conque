# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Uninstall: restores the files and the login shell saved by the first install.
# Distribution packages (zsh, git...) are kept: other programs may use them.

conque_is_installed() { conque_has_backup; }

conque_uninstall() {
	local shell home
	home="$(conque_home)"
	if ! conque_is_installed; then
		conque_info "$(msg step.nothing_to_uninstall)"
		rm -rf "$home"
		return 0
	fi
	conque_restore_backup
	shell="$(conque_original_shell)"
	if [[ -n "$shell" ]]; then
		conque_set_login_shell "$shell"
	fi
	conque_remove_font
	rm -rf "$home" "$(dirname "$(conque_log_file)")"
	conque_info "$(msg step.uninstalled)"
}
