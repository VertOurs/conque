# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Base packages from the distribution, login shell and font.

# Generic requirement name and the command that proves it is installed.
readonly -a CONQUE_REQUIREMENTS=(
	"zsh:zsh"
	"git:git"
	"curl:curl"
	"tar:tar"
	"gzip:gzip"
	"xz:xz"
	"fontconfig:fc-cache"
	"findutils:find"
	"usermod:usermod"
	"ca-certificates:"
)

# True when a command exists, also in the sbin directories: on Debian and
# Ubuntu they are not in a normal user's PATH, but usermod lives there and runs
# through sudo, whose PATH has them.
conque_has_command() { # command
	local dir
	command -v "$1" >/dev/null && return 0
	for dir in ${CONQUE_SBIN_DIRS:-/usr/sbin /sbin}; do
		[[ -x "$dir/$1" ]] && return 0
	done
	return 1
}

# Prints the generic names of missing requirements. CA certificates are always
# listed when something else is missing, since no command proves them.
conque_missing_requirements() {
	local item name command
	local -a missing=()
	for item in "${CONQUE_REQUIREMENTS[@]}"; do
		name="${item%%:*}"
		command="${item#*:}"
		if [[ -n "$command" ]] && ! conque_has_command "$command"; then
			missing+=("$name")
		fi
	done
	if ((${#missing[@]})); then
		printf '%s\n' "${missing[@]}" ca-certificates
	fi
}

# Runs a package manager command as root. During a logged run its output, often
# hundreds of lines, goes to the log only; if the command fails, its last lines
# are shown. Outside a logged run (packages needed before the menus) the output
# stays on the terminal.
conque_run_pkg() { # command...
	local out status=0
	if [[ -z "${CONQUE_LOG_FILE:-}" ]]; then
		conque_run_as_root "$@"
		return
	fi
	out="$(mktemp)"
	conque_run_as_root "$@" >"$out" 2>&1 || status=$?
	cat "$out" >>"$CONQUE_LOG_FILE"
	if ((status)); then
		tail -n 20 "$out" >&2
	fi
	rm -f "$out"
	return "$status"
}

# Installs missing base packages with the given adapter.
conque_ensure_requirements() { # adapter
	local adapter="$1" name
	local -a generic packages=()
	mapfile -t generic < <(conque_missing_requirements)
	((${#generic[@]})) || return 0
	for name in "${generic[@]}"; do
		packages+=("$("conque_pkg_${adapter}_package" "$name")")
	done
	conque_info "$(msg step.packages "${packages[*]}")"
	"conque_pkg_${adapter}_install" "${packages[@]}"
}

# Path of zsh as registered in /etc/shells, so login managers accept it.
conque_zsh_path() {
	local path
	path="$(grep -E '^/[^#]*/zsh$' "${CONQUE_SHELLS_FILE:-/etc/shells}" 2>/dev/null | head -n 1)"
	if [[ -n "$path" && -x "$path" ]]; then
		printf '%s\n' "$path"
	else
		command -v zsh
	fi
}

conque_login_shell() {
	getent passwd "$(conque_current_user)" | cut -d: -f7
}

conque_set_login_shell() { # path
	local shell="$1"
	[[ "$(conque_login_shell)" == "$shell" ]] && return 0
	conque_info "$(msg step.login_shell "$shell")"
	conque_run_as_root usermod --shell "$shell" "$(conque_current_user)"
}

# Reads the whole family list before matching: with pipefail, `fc-list | grep -q`
# fails when grep exits early and fc-list gets SIGPIPE on a long font list.
conque_font_installed() {
	local families
	command -v fc-list >/dev/null || return 1
	families="$(fc-list : family 2>>"$(conque_log_target)")" || return 1
	[[ "$families" == *"JetBrainsMono Nerd Font"* ]]
}

# Installs the pinned Nerd Font for the current user.
conque_install_font() {
	local dir tmp sha
	dir="$(conque_font_dir)"
	sha="$(conque_binary_entry nerd-font | cut -f2)"
	# Already installed from the same pinned archive: nothing to download.
	if [[ "$(cat "$dir/.conque-font.sha256" 2>/dev/null)" == "$sha" ]] && conque_font_installed; then
		return 0
	fi
	tmp="$(mktemp -d)"
	# The font is optional: a failed download or extraction falls back to the
	# plain theme. The cause goes to the log.
	if ! conque_fetch_archive nerd-font "$tmp" 2>>"$(conque_log_target)"; then
		rm -rf "$tmp"
		return 1
	fi
	mkdir -p "$dir"
	find "$tmp" -type f -name 'JetBrainsMonoNerdFont-*.ttf' -exec install -m 0644 {} "$dir/" \;
	rm -rf "$tmp"
	fc-cache -f "$dir" >>"$(conque_log_target)" 2>&1 || true
	if conque_font_installed; then
		printf '%s\n' "$sha" >"$dir/.conque-font.sha256"
		return 0
	fi
	{
		printf 'Font check: fc-list does not list "JetBrainsMono Nerd Font".\n'
		printf 'Files in %s:\n' "$dir"
		ls -l "$dir" 2>&1 || true
	} >>"$(conque_log_target)"
	return 1
}

conque_remove_font() {
	local dir
	dir="$(conque_font_dir)"
	[[ -d "$dir" ]] || return 0
	rm -rf "$dir"
	fc-cache -f >>"$(conque_log_target)" 2>&1 || true
}
