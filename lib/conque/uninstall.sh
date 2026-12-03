# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Uninstall: restores the files and the login shell saved by the first install.
# Distribution packages (zsh, git...) are kept: other programs may use them.
# The backup lives in the Conque directory, so that directory is removed last.

conque_is_installed() { conque_has_backup; }

# True when the Conque directory only holds what Conque puts there (or does
# not exist). CONQUE_HOME or XDG_DATA_HOME may point anywhere: a directory with
# anything else in it is never deleted.
conque_home_is_ours() {
	local home entry
	home="$(conque_home)"
	[[ -d "$home" ]] || return 0
	while IFS= read -r entry; do
		case "$entry" in
		antidote | app | bin | state | tools | config.zsh | starship.toml | starship.toml.new) ;;
		plugins | plugins.new | plugins.old | plugins*.txt | plugins*.zsh | plugins*.zsh.new | app.new) ;;
		*) return 1 ;;
		esac
	done < <(find "$home" -mindepth 1 -maxdepth 1 -printf '%f\n')
}

# Removes the Conque directory, unless it holds files that are not Conque's.
conque_remove_home() {
	local home
	home="$(conque_home)"
	if ! conque_home_is_ours; then
		conque_die "$(msg error.foreign_home "$home")"
	fi
	rm -rf "$home"
}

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
	local shell
	if ! conque_is_installed; then
		conque_info "$(msg step.nothing_to_uninstall)"
		conque_remove_home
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
	conque_remove_home
	rm -rf "$(dirname "$(conque_log_file uninstall)")"
	conque_untrap_errors
	conque_info "$(msg step.uninstalled "${shell:-/bin/bash}")"
}
