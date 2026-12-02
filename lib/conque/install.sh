# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Install and update. Safe to run again: a second run is an update.

readonly CONQUE_ANTIDOTE_VERSION="2.4.0"
readonly CONQUE_ANTIDOTE_COMMIT="db7fc72fe4def06248893584f43857c0858a7a3e"

# Checks that the system can be handled and prints the package adapter to use.
conque_preflight() {
	if conque_is_nixos; then
		conque_die "$(msg error.nixos)"
	fi
	conque_arch >/dev/null || conque_die "$(msg error.arch "$(uname -m)")"
	conque_detect_adapter || conque_die "$(msg error.unsupported "$(conque_os_field PRETTY_NAME)")"
}

# Copies the running Conque into its home so that `conque` keeps working
# after the downloaded copy is deleted.
conque_copy_app() {
	local home app
	home="$(conque_home)"
	app="$home/app"
	[[ "$(conque_root)" -ef "$app" ]] && return 0
	rm -rf "$app.new"
	mkdir -p "$app.new"
	cp -R "$(conque_root)/bin" "$(conque_root)/lib" "$(conque_root)/share" "$app.new/"
	rm -rf "$app"
	mv "$app.new" "$app"
}

conque_install_antidote() {
	local dir
	dir="$(conque_home)/antidote"
	if [[ "$(git -C "$dir" rev-parse HEAD 2>/dev/null)" == "$CONQUE_ANTIDOTE_COMMIT" ]]; then
		return 0
	fi
	rm -rf "$dir"
	git -c advice.detachedHead=false clone --quiet --depth 1 \
		--branch "v$CONQUE_ANTIDOTE_VERSION" https://github.com/mattmc3/antidote.git "$dir"
	if [[ "$(git -C "$dir" rev-parse HEAD)" != "$CONQUE_ANTIDOTE_COMMIT" ]]; then
		rm -rf "$dir"
		conque_die "$(msg error.pin_mismatch antidote)"
	fi
}

# Clones the pinned plugins and generates the static files sourced by zsh.
# Plugins are cloned again on every run, so a changed pin always applies.
conque_bundle_plugins() { # ids...
	local home list
	home="$(conque_home)"
	rm -rf "$home/plugins"
	conque_render_bundle_lists "$home" "$@"
	for list in plugins-pre plugins; do
		# antidote fails on an empty list (for example no fpath plugin selected).
		if [[ ! -s "$home/$list.txt" ]]; then
			: >"$home/$list.zsh"
			continue
		fi
		ANTIDOTE_HOME="$home/plugins" zsh -fc \
			'source "$1/antidote.zsh" && antidote bundle <"$2" >"$3"' \
			conque "$home/antidote" "$home/$list.txt" "$home/$list.zsh.new"
		mv "$home/$list.zsh.new" "$home/$list.zsh"
	done
}

# Installs selected command line tools and removes the ones no longer selected.
conque_sync_binaries() { # ids...
	local bin_dir id
	bin_dir="$(conque_bin_dir)"
	conque_install_binary starship "$bin_dir"
	while IFS= read -r id; do
		[[ "$(conque_extension_field "$id" kind)" == "bin" ]] || continue
		if conque_contains "$id" "$@"; then
			conque_install_binary "$(conque_extension_field "$id" source)" "$bin_dir"
		else
			rm -f "$bin_dir/$id" "$bin_dir/.$id.sha256"
		fi
	done < <(conque_extension_ids)
}

# Prints the theme actually used: icon themes fall back to plain without the font.
conque_apply_font() { # theme
	local theme="$1"
	if conque_theme_needs_font "$theme"; then
		conque_info "$(msg step.font)"
		if ! conque_install_font; then
			conque_warn "$(msg warn.font_fallback)"
			theme="plain"
		fi
	fi
	printf '%s\n' "$theme"
}

conque_write_install_record() { # theme ids...
	local theme="$1"
	shift
	{
		printf 'version\t%s\n' "$CONQUE_VERSION"
		printf 'theme\t%s\n' "$theme"
		printf 'extensions\t%s\n' "$*"
	} >"$(conque_state_dir)/install.tsv"
}

# Checks that an interactive zsh reads the configuration to its end. The exit
# status of ~/.zshrc.local must not matter, so the probe is a function that
# zshrc.zsh defines near its end.
conque_zsh_loads() { # zsh_path
	"$1" -i -c 'typeset -f mkcd >/dev/null' </dev/null >/dev/null 2>&1
}

# Log of the last install, kept outside the Conque data directory so that it
# survives a failure that happens before that directory exists.
conque_log_file() {
	printf '%s/conque/install.log\n' "${XDG_STATE_HOME:-$HOME/.local/state}"
}

# Names the current step, for the failure report.
conque_step() { # phase
	CONQUE_STEP="$(msg "phase.$1")"
}

# ERR trap of the install: reports the failed step and command, then exits with
# the command's status. Failures inside command substitutions are left to the
# caller, which fails in turn at the install level. When conque_die has already
# explained the error, it leaves a marker and no second report is printed.
conque_on_error() { # status command
	local status="$1" command="$2"
	((BASH_SUBSHELL == CONQUE_TRAP_LEVEL)) || return 0
	trap - ERR
	if [[ -z "${CONQUE_FAILED_MARK:-}" || ! -e "$CONQUE_FAILED_MARK" ]]; then
		{
			printf '\n%s\n' "$(msg error.step_failed "$CONQUE_STEP")"
			printf '%s\n' "$(msg error.failed_command "$command")"
			printf '%s\n' "$(msg error.exit_code "$status")"
			printf '%s\n' "$(msg error.log_file "$(conque_log_file)")"
			if conque_has_backup; then
				printf '%s\n' "$(msg error.backup_safe "$(conque_state_dir)" "$(conque_root)/bin/conque uninstall")"
			else
				printf '%s\n' "$(msg error.nothing_changed)"
			fi
		} >&2
	fi
	exit "$status"
}

# Runs the install with its output copied to the log file. Returns its status.
conque_install_logged() { # theme ids...
	local log
	log="$(conque_log_file)"
	mkdir -p "${log%/*}"
	CONQUE_FAILED_MARK="${log%/*}/.failed"
	rm -f "$CONQUE_FAILED_MARK"
	conque_install "$@" 2>&1 | tee "$log"
}

# Main install entry point. Arguments: theme, then extension ids (already resolved).
conque_install() { # theme ids...
	local theme="$1" adapter icons=0 zsh_path
	shift
	CONQUE_TRAP_LEVEL="$BASH_SUBSHELL"
	trap 'conque_on_error "$?" "$BASH_COMMAND"' ERR
	conque_step preflight
	adapter="$(conque_preflight)"
	conque_info "$(msg step.detected "$(conque_os_field PRETTY_NAME)" "$adapter")"
	conque_step packages
	conque_ensure_requirements "$adapter"
	conque_step backup
	mkdir -p "$(conque_home)" "$(conque_state_dir)"
	conque_backup_once
	conque_step app
	conque_copy_app
	conque_step binaries
	conque_info "$(msg step.binaries)"
	conque_sync_binaries "$@"
	conque_step plugins
	conque_info "$(msg step.plugins)"
	conque_install_antidote
	conque_bundle_plugins "$@"
	conque_step font
	theme="$(conque_apply_font "$theme")"
	conque_theme_needs_font "$theme" && icons=1
	conque_step config
	conque_render_starship "$theme" "$(conque_bin_dir)/starship"
	conque_render_config_zsh "$icons" "$@"
	conque_render_zshrc
	conque_write_install_record "$theme" "$@"
	conque_step zsh_check
	zsh_path="$(conque_zsh_path)"
	conque_zsh_loads "$zsh_path" || conque_die "$(msg error.zsh_check)"
	conque_step login_shell
	conque_set_login_shell "$zsh_path"
	trap - ERR
	conque_info "$(msg step.done)"
}
