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

# Root access is needed for missing base packages and to change the login
# shell. It is checked here, before anything is modified and before the
# downloads, not at the last step. Missing packages without root access stop
# the install; a login shell that cannot be changed does not: the install goes
# on and ends with the command to run (CONQUE_KEEP_LOGIN_SHELL).
conque_check_privileges() {
	local missing zsh_path
	CONQUE_KEEP_LOGIN_SHELL=0
	if conque_is_root; then
		# Often a mistake (sudo conque install): this configures root itself.
		conque_warn "$(msg warn.root "$HOME")"
		return 0
	fi
	missing="$(conque_missing_requirements)"
	zsh_path="$(conque_zsh_path 2>/dev/null || true)"
	if [[ -z "$missing" && -n "$zsh_path" && "$(conque_login_shell)" == "$zsh_path" ]]; then
		return 0
	fi
	if conque_root_available; then
		return 0
	fi
	if [[ -n "$missing" ]]; then
		conque_die "$(msg error.need_root "${missing//$'\n'/ }")"
	fi
	conque_warn "$(msg warn.no_root_login_shell)"
	CONQUE_KEEP_LOGIN_SHELL=1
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
# Plugins are cloned again on every run, so a changed pin always applies. The
# clones go to a staging directory: the plugins and files in use are replaced
# only once every clone succeeded, so a failed update (no network) leaves the
# current install working.
conque_bundle_plugins() { # ids...
	local home stage list content
	home="$(conque_home)"
	stage="$home/plugins.new"
	rm -rf "$stage" "$home/plugins.old"
	conque_render_bundle_lists "$home" "$@"
	conque_reuse_plugin_clones "$home/plugins" "$stage" "$home/plugins-pre.txt" "$home/plugins.txt"
	for list in plugins-pre plugins; do
		# antidote fails on an empty list (for example no fpath plugin selected).
		if [[ ! -s "$home/$list.txt" ]]; then
			: >"$home/$list.zsh.new"
			continue
		fi
		ANTIDOTE_HOME="$stage" zsh -fc \
			'source "$1/antidote.zsh" && antidote bundle <"$2" >"$3"' \
			conque "$home/antidote" "$home/$list.txt" "$home/$list.zsh.new"
	done
	mkdir -p "$stage"
	if [[ -e "$home/plugins" ]]; then
		mv "$home/plugins" "$home/plugins.old"
	fi
	mv "$stage" "$home/plugins"
	rm -rf "$home/plugins.old"
	# antidote writes absolute paths, with a literal $HOME for paths under the
	# home directory: point both forms to the final directory.
	for list in plugins-pre plugins; do
		content="$(<"$home/$list.zsh.new")"
		content="${content//"$stage/"/"$home/plugins/"}"
		if [[ "$stage" == "$HOME"/* ]]; then
			content="${content//"\$HOME${stage#"$HOME"}/"/"\$HOME${home#"$HOME"}/plugins/"}"
		fi
		printf '%s\n' "$content" >"$home/$list.zsh.new"
		mv "$home/$list.zsh.new" "$home/$list.zsh"
	done
}

# Copies into the staging directory the clones already at their pinned commit,
# where antidote finds them and does not clone again: only new or changed
# plugins need the network.
conque_reuse_plugin_clones() { # from to lists...
	local from="$1" to="$2" source pin rest dir
	shift 2
	while read -r source pin rest; do
		[[ -n "$source" ]] || continue
		dir="github.com/$source"
		[[ -d "$from/$dir" ]] || continue
		[[ "$(git -C "$from/$dir" rev-parse HEAD 2>/dev/null)" == "${pin#pin:}" ]] || continue
		mkdir -p "$to/${dir%/*}"
		cp -a "$from/$dir" "$to/$dir"
	done < <(cat "$@")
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
			conque_warn "$(msg warn.font_fallback "$(conque_log_file install)")"
			theme="plain"
		fi
	fi
	printf '%s\n' "$theme"
}

# Prints the theme of the current install, with former ids (icons, brackets)
# mapped to their new theme. Prints nothing when Conque is not installed.
conque_installed_theme() {
	local theme
	theme="$(awk -F'\t' '$1 == "theme" { print $2 }' "$(conque_state_dir)/install.tsv" 2>/dev/null)" || return 0
	[[ -n "$theme" ]] || return 0
	conque_theme_canonical "$theme" || true
}

# Prints the extensions of the current install, one per line, without the ones
# that left the catalog. Prints nothing when Conque is not installed.
conque_installed_extensions() {
	local line id
	line="$(awk -F'\t' '$1 == "extensions" { print $2 }' "$(conque_state_dir)/install.tsv" 2>/dev/null)" || return 0
	for id in $line; do
		if conque_is_extension "$id"; then
			printf '%s\n' "$id"
		fi
	done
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
	"$1" -i -c 'typeset -f mkcd >/dev/null' </dev/null >>"$(conque_log_target)" 2>&1
}

# End of the install failure report: whether anything was modified yet.
conque_install_error_tail() {
	if conque_has_backup; then
		printf '%s\n' "$(msg error.backup_safe "$(conque_state_dir)" "$(conque_root)/bin/conque uninstall")"
	else
		printf '%s\n' "$(msg error.nothing_changed)"
	fi
}

# Main install entry point. Arguments: theme, then extension ids (already resolved).
conque_install() { # theme ids...
	local theme="$1" adapter icons=0 zsh_path manual_shell=0
	shift
	conque_trap_errors install
	conque_step preflight
	adapter="$(conque_preflight)"
	conque_info "$(msg step.detected "$(conque_os_field PRETTY_NAME)" "$adapter")"
	conque_step privileges
	conque_check_privileges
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
	# The configuration is in place and works: a login shell that cannot be
	# changed is not a failed install, the user gets the command to run.
	if ((CONQUE_KEEP_LOGIN_SHELL)) || ! conque_set_login_shell "$zsh_path"; then
		manual_shell=1
	fi
	conque_untrap_errors
	conque_info "$(conque_done_message "$theme")"
	if ((manual_shell)); then
		conque_warn "$(msg warn.login_shell_manual "chsh -s $zsh_path")"
	fi
}

# Final message. The font advice only makes sense for an icon theme whose
# font is really installed.
conque_done_message() { # theme
	msg step.done
	if conque_theme_needs_font "$1" && conque_font_installed; then
		printf ' '
		msg step.font_hint
	fi
}
