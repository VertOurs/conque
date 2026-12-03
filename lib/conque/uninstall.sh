# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Uninstall: restores the files and the login shell saved by the first install.
# Distribution packages (zsh, git...) are kept: other programs may use them.
# The backup lives in the Conque directory, so that directory is removed last.

conque_is_installed() { conque_has_backup; }

# End of the uninstall failure report: what is back in place, what is not, with
# the commands to finish by hand in the right order, and where the backup is.
conque_uninstall_error_tail() {
	local state path presence index shell
	local -a restored=() pending=()
	state="$(conque_state_dir)"
	if conque_has_backup; then
		while IFS=$'\t' read -r path presence index; do
			if conque_contains "$path" "${CONQUE_RESTORED[@]}"; then
				restored+=("$path")
			elif [[ "$presence" == "present" ]]; then
				pending+=("$path: cp -a -- $(printf '%q' "$state/files/$index") $(printf '%q' "$path")")
			else
				pending+=("$path: rm -f -- $(printf '%q' "$path")")
			fi
		done <"$(conque_backup_index)"
	fi
	shell="$(conque_original_shell)"
	if [[ -n "$shell" ]]; then
		if ((CONQUE_SHELL_RESTORED)); then
			restored+=("$(msg restore.item_shell "$shell")")
		else
			pending+=("$(msg restore.item_shell "$shell"): sudo usermod --shell $shell $(conque_current_user)")
		fi
	fi
	if ((CONQUE_FONT_REMOVED)); then
		restored+=("$(msg restore.item_font)")
	else
		pending+=("$(msg restore.item_font): rm -rf -- $(printf '%q' "$(conque_font_dir)")")
	fi
	pending+=("$(msg restore.item_files): rm -rf -- $(printf '%q' "$(conque_home)")")

	printf '\n%s\n' "$(msg restore.done)"
	((${#restored[@]})) || restored=("$(msg restore.nothing)")
	printf '  - %s\n' "${restored[@]}"
	printf '%s\n' "$(msg restore.pending)"
	printf '  - %s\n' "${pending[@]}"
	printf '%s\n' "$(msg restore.backup "$state")"
}

conque_uninstall() {
	local shell home
	home="$(conque_home)"
	if ! conque_is_installed; then
		conque_info "$(msg step.nothing_to_uninstall)"
		rm -rf "$home"
		return 0
	fi
	CONQUE_RESTORED=()
	CONQUE_SHELL_RESTORED=0
	CONQUE_FONT_REMOVED=0
	conque_trap_errors uninstall
	conque_step restore_files
	conque_preserve_zshrc_edits
	conque_restore_backup
	conque_step restore_shell
	shell="$(conque_original_shell)"
	if [[ -n "$shell" ]]; then
		conque_set_login_shell "$shell"
		CONQUE_SHELL_RESTORED=1
	fi
	conque_step remove_font
	conque_remove_font
	CONQUE_FONT_REMOVED=1
	conque_step remove_files
	rm -rf "$home" "$(dirname "$(conque_log_file uninstall)")"
	conque_untrap_errors
	conque_info "$(msg step.uninstalled "${shell:-/bin/bash}")"
}
