# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Backup of the user's configuration before the first install, and its restore.
# The backup is taken once: later runs are updates and must not overwrite it.

# Files Conque writes outside its own directory.
conque_managed_files() {
	conque_zshrc_path
}

conque_backup_index() { printf '%s/backup.tsv\n' "$(conque_state_dir)"; }

conque_has_backup() { [[ -f "$(conque_backup_index)" ]]; }

conque_original_shell() {
	cat "$(conque_state_dir)/original-shell" 2>/dev/null || true
}

# Saves each managed file (or notes that it is absent) and the login shell.
# The index is written last, so an interrupted backup is taken again next time.
conque_backup_once() {
	conque_has_backup && return 0
	local state path i=0
	state="$(conque_state_dir)"
	rm -rf "$state/files"
	mkdir -p "$state/files"
	conque_login_shell >"$state/original-shell"
	while IFS= read -r path; do
		if [[ -e "$path" || -L "$path" ]]; then
			cp -a -- "$path" "$state/files/$i"
			printf '%s\tpresent\t%s\n' "$path" "$i"
		else
			printf '%s\tabsent\t-\n' "$path"
		fi
		i=$((i + 1))
	done < <(conque_managed_files) >"$state/backup.tsv.partial"
	mv "$state/backup.tsv.partial" "$(conque_backup_index)"
	conque_info "$(msg step.backup "$state")"
}

# Puts every managed file back as it was before the first install.
# CONQUE_RESTORED lists the files already put back, for the failure report.
conque_restore_backup() {
	local state path presence index
	state="$(conque_state_dir)"
	CONQUE_RESTORED=()
	conque_has_backup || return 0
	while IFS=$'\t' read -r path presence index; do
		rm -f -- "$path"
		if [[ "$presence" == "present" ]]; then
			cp -a -- "$state/files/$index" "$path"
		fi
		CONQUE_RESTORED+=("$path")
	done <"$(conque_backup_index)"
}
