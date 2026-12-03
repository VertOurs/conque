# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Core helpers: paths, logging and privilege escalation.
# Core modules never talk to the user interactively; see docs/ARCHITECTURE.md.

# shellcheck disable=SC2034 # read by the command line layer
readonly CONQUE_VERSION="0.3.0"

# Root of the Conque source tree (bin/, lib/, share/).
conque_root() {
	printf '%s\n' "${CONQUE_ROOT:?CONQUE_ROOT is not set}"
}

# Per-user data directory owned by Conque.
conque_home() {
	printf '%s\n' "${CONQUE_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/conque}"
}

conque_state_dir() { printf '%s/state\n' "$(conque_home)"; }
conque_bin_dir() { printf '%s/bin\n' "$(conque_home)"; }

conque_font_dir() {
	printf '%s/fonts/conque\n' "${XDG_DATA_HOME:-$HOME/.local/share}"
}

# Directory where zsh reads its .zshrc: ZDOTDIR when the user sets it (most
# often in ~/.zshenv), else HOME. zsh itself answers, since it reads ~/.zshenv.
# Before zsh is installed, nobody has set a ZDOTDIR for it.
conque_zdotdir() {
	local dir=""
	if command -v zsh >/dev/null; then
		dir="$(zsh -c 'print -r -- "${ZDOTDIR:-}"' 2>/dev/null | tail -n 1)" || dir=""
	fi
	if [[ "$dir" == /* && -d "$dir" ]]; then
		printf '%s\n' "$dir"
	else
		printf '%s\n' "$HOME"
	fi
}

conque_zshrc_path() { printf '%s/.zshrc\n' "$(conque_zdotdir)"; }

conque_current_user() { id -un; }

conque_info() { printf '%s\n' "$*" >&2; }
conque_warn() { printf '%s %s\n' "$(msg log.warning)" "$*" >&2; }

# Prints an error without stopping: the caller decides whether it is fatal.
conque_error() { printf '%s %s\n' "$(msg log.error)" "$*" >&2; }

# Stops after an error already printed with conque_error.
conque_abort() {
	# Tells the install error trap that this failure is already explained.
	if [[ -n "${CONQUE_FAILED_MARK:-}" ]]; then
		: >"$CONQUE_FAILED_MARK"
	fi
	exit 1
}

conque_die() {
	conque_error "$*"
	conque_abort
}

conque_is_root() { ((EUID == 0)); }

# True when commands can run as root: already root, or sudo accepts the user
# (sudo -v asks for the password now, if one is needed, and runs nothing).
conque_root_available() {
	conque_is_root && return 0
	command -v sudo >/dev/null || return 1
	sudo -v
}

# Runs a command as root: directly when already root, through sudo otherwise.
conque_run_as_root() {
	if ((EUID == 0)); then
		"$@"
	elif command -v sudo >/dev/null; then
		sudo -- "$@"
	else
		conque_die "$(msg error.no_sudo)"
	fi
}

# Returns 0 when the word is present in the remaining arguments.
conque_contains() {
	local needle="$1" item
	shift
	for item in "$@"; do
		[[ "$item" == "$needle" ]] && return 0
	done
	return 1
}
