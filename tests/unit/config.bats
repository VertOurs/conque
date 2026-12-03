#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
	mkdir -p "$(conque_home)"
}

@test "plugin bundle lines are pinned" {
	run conque_antidote_line zsh-autosuggestions
	[ "$output" = "zsh-users/zsh-autosuggestions pin:e52ee8ca55bcc56a17c828767a3f98f22a68d4eb" ]
}

@test "fpath extensions only extend fpath" {
	run conque_antidote_line zsh-completions
	[[ "$output" == "zsh-users/zsh-completions pin:"*" kind:fpath path:src" ]]
}

@test "binary extensions have no bundle line" {
	run conque_antidote_line fzf
	[ -z "$output" ]
}

@test "bundle lists separate fpath plugins from the others" {
	dir="$BATS_TEST_TMPDIR"
	conque_render_bundle_lists "$dir" zsh-completions fzf fzf-tab zsh-autosuggestions
	[ "$(wc -l <"$dir/plugins-pre.txt")" -eq 1 ]
	grep -q zsh-completions "$dir/plugins-pre.txt"
	[ "$(cut -d' ' -f1 "$dir/plugins.txt" | tr '\n' ' ')" = "Aloxaf/fzf-tab zsh-users/zsh-autosuggestions " ]
}

@test "config.zsh lists features, icons and loads the shared file" {
	conque_render_config_zsh 1 zsh-autosuggestions fzf
	file="$(conque_home)/config.zsh"
	grep -qx 'typeset -ga CONQUE_FEATURES=(zsh-autosuggestions fzf)' "$file"
	grep -qx 'typeset -g CONQUE_ICONS=1' "$file"
	grep -q 'app/share/zsh/zshrc.zsh' "$file"
	grep -q 'STARSHIP_CONFIG=' "$file"
}

@test "zshrc loads Conque and falls back to zshrc.local" {
	conque_render_zshrc
	grep -q 'Managed by Conque' "$HOME/.zshrc"
	grep -q "source $(conque_home)/config.zsh" "$HOME/.zshrc"
	grep -q '.zshrc.local' "$HOME/.zshrc"
}

@test "Starship status is enabled inside an existing status table" {
	f="$BATS_TEST_TMPDIR/s.toml"
	printf '[status]\nsymbol = "x"\n\n[sudo]\nsymbol = "s"\n' >"$f"
	conque_starship_enable_status "$f"
	[ "$(sed -n 2p "$f")" = "disabled = false" ]
	[ "$(grep -c '^\[status\]' "$f")" -eq 1 ]
}

@test "Starship status table is added when the preset has none" {
	f="$BATS_TEST_TMPDIR/s.toml"
	printf '[git_branch]\nsymbol = "b"\n' >"$f"
	conque_starship_enable_status "$f"
	grep -A1 '^\[status\]' "$f" | grep -q 'disabled = false'
}

@test "Starship config is generated from the theme preset" {
	fake="$BATS_TEST_TMPDIR/starship"
	printf '#!/bin/sh\n[ "$1" = preset ] && printf "# preset %%s\\n[status]\\n" "$2"\n' >"$fake"
	chmod +x "$fake"
	conque_render_starship plain "$fake"
	file="$(conque_home)/starship.toml"
	grep -q '# preset plain-text-symbols' "$file"
	grep -q 'disabled = false' "$file"
	[ ! -e "$file.new" ]
}

@test "an empty bundle list gives an empty file without calling antidote" {
	# Fake zsh records each antidote run and writes a bundle line.
	zsh() {
		echo "$5" >>"$BATS_TEST_TMPDIR/bundled"
		echo "source plugin" >"$6"
	}
	conque_bundle_plugins zsh-abbr
	[ "$(cat "$(conque_home)/plugins-pre.zsh")" = "" ]
	[ -e "$(conque_home)/plugins-pre.zsh" ]
	[ "$(cat "$(conque_home)/plugins.zsh")" = "source plugin" ]
	[ "$(wc -l <"$BATS_TEST_TMPDIR/bundled")" -eq 1 ]
	grep -q 'plugins.txt$' "$BATS_TEST_TMPDIR/bundled"
}

@test "plugins are cloned aside and point to the final directory" {
	home="$(conque_home)"
	mkdir -p "$home/plugins/old-plugin"
	# Fake zsh: antidote clones into ANTIDOTE_HOME and writes absolute paths.
	# Like antidote, it writes paths under the home directory with a literal $HOME.
	zsh() {
		mkdir -p "$ANTIDOTE_HOME/github.com/x/y"
		echo "source \"$ANTIDOTE_HOME/github.com/x/y/y.plugin.zsh\"" >"$6"
		echo "fpath+=( \"\$HOME${ANTIDOTE_HOME#"$HOME"}/github.com/x/y\" )" >>"$6"
	}
	conque_bundle_plugins zsh-autosuggestions zsh-completions
	[ -d "$home/plugins/github.com/x/y" ]
	[ ! -e "$home/plugins/old-plugin" ]
	[ ! -e "$home/plugins.new" ]
	[ "$(sed -n 1p "$home/plugins.zsh")" = "source \"$home/plugins/github.com/x/y/y.plugin.zsh\"" ]
	[ "$(sed -n 2p "$home/plugins.zsh")" = "fpath+=( \"\$HOME/.local/share/conque/plugins/github.com/x/y\" )" ]
	refute grep -q 'plugins.new' "$home/plugins-pre.zsh" "$home/plugins.zsh"
}

@test "a failed plugin update leaves the installed plugins and files in place" {
	home="$(conque_home)"
	mkdir -p "$home/plugins/github.com/x/y"
	echo 'source "installed"' >"$home/plugins.zsh"
	echo 'fpath+=( "installed" )' >"$home/plugins-pre.zsh"
	# No network: the first clone works, the second one fails.
	zsh() {
		if [[ "$5" == *plugins.txt ]]; then
			echo "fatal: unable to access github.com" >&2
			return 128
		fi
		mkdir -p "$ANTIDOTE_HOME/partial"
		echo 'fpath+=( "partial" )' >"$6"
	}
	# Strict mode, as in bin/conque: the failed clone stops the update.
	export -f zsh
	run bash -c 'set -Eeuo pipefail; source "$CONQUE_ROOT/tests/helpers.bash"; load_core; conque_bundle_plugins zsh-autosuggestions zsh-completions'
	[ "$status" -eq 128 ]
	[ -d "$home/plugins/github.com/x/y" ]
	[ ! -e "$home/plugins/partial" ]
	[ "$(cat "$home/plugins.zsh")" = 'source "installed"' ]
	[ "$(cat "$home/plugins-pre.zsh")" = 'fpath+=( "installed" )' ]
}

@test "clones already at their pinned commit are reused, others are left to antidote" {
	from="$BATS_TEST_TMPDIR/plugins" to="$BATS_TEST_TMPDIR/stage"
	for repo in a/kept b/moved; do
		git init -q "$from/github.com/$repo"
		git -C "$from/github.com/$repo" -c user.name=t -c user.email=t@example.invalid \
			commit -q --allow-empty -m init
	done
	kept="$(git -C "$from/github.com/a/kept" rev-parse HEAD)"
	printf 'a/kept pin:%s\n' "$kept" >"$BATS_TEST_TMPDIR/pre.txt"
	printf 'b/moved pin:%s\nc/new pin:%s\n' "$(printf '1%.0s' {1..40})" "$kept" >"$BATS_TEST_TMPDIR/main.txt"
	conque_reuse_plugin_clones "$from" "$to" "$BATS_TEST_TMPDIR/pre.txt" "$BATS_TEST_TMPDIR/main.txt"
	[ "$(git -C "$to/github.com/a/kept" rev-parse HEAD)" = "$kept" ]
	[ ! -e "$to/github.com/b/moved" ]
	[ ! -e "$to/github.com/c/new" ]
	# The installed clones stay in place until the update succeeds.
	[ -d "$from/github.com/a/kept/.git" ]
}

# A preset reduced to its top-level lines, then one table.
preset_file() { # top-level lines...
	local file="$BATS_TEST_TMPDIR/preset.toml"
	{
		printf '%s\n' "$@"
		printf '\n[git_status]\nformat = "[$all_status]($style)"\n'
	} >"$file"
	printf '%s\n' "$file"
}

@test "a preset format without exit code and duration gets them before the prompt symbol" {
	# Like tokyo-night: its own format, neither $status nor $cmd_duration.
	file="$(preset_file '"$schema" = "https://starship.rs/config-schema.json"' 'format = "$directory$git_branch$git_status\n$character"')"
	conque_starship_patch "$file"
	grep -qxF 'format = "$directory$git_branch$git_status\n$cmd_duration$status$character"' "$file"
	refute grep -q '^right_format' "$file"
	grep -qxF 'disabled = false' "$file"
}

@test "a format without a prompt symbol gets them on the right" {
	# Like pastel-powerline: no $character in its format.
	file="$(preset_file 'format = "$directory$git_branch$time"')"
	conque_starship_keep_status_and_duration "$file"
	[ "$(head -n 1 "$file")" = 'right_format = "$cmd_duration$status"' ]
}

@test "only the missing module is added" {
	# Like catppuccin-powerline: the duration is already in the format.
	file="$(preset_file 'format = "$directory$cmd_duration$line_break$character"')"
	conque_starship_keep_status_and_duration "$file"
	grep -qxF 'format = "$directory$cmd_duration$line_break$status$character"' "$file"
}

@test "an existing right_format receives the missing module" {
	file="$(preset_file 'format = "$directory"' 'right_format = "$directory$status"')"
	conque_starship_keep_status_and_duration "$file"
	grep -qxF 'right_format = "$directory$status$cmd_duration"' "$file"
	[ "$(grep -c '^right_format' "$file")" -eq 1 ]
}

@test "presets with Starship's default format or \$all are left as they are" {
	file="$(preset_file '"$schema" = "x"')"
	cp "$file" "$file.orig"
	conque_starship_keep_status_and_duration "$file"
	cmp "$file" "$file.orig"
	file="$(preset_file 'format = "$all"')"
	cp "$file" "$file.orig"
	conque_starship_keep_status_and_duration "$file"
	cmp "$file" "$file.orig"
}

@test "git_status in a format does not count as the exit code" {
	file="$(preset_file 'format = "$git_status$cmd_duration$character"')"
	conque_starship_keep_status_and_duration "$file"
	grep -qxF 'format = "$git_status$cmd_duration$status$character"' "$file"
}

@test "a multi-line format with lines starting with [ is read to its end" {
	# Like catppuccin-powerline: the duration is on a later line of the format.
	file="$BATS_TEST_TMPDIR/preset.toml"
	cat >"$file" <<'TOML'
format = """
[](red)\
$directory\
[](bg:peach fg:red)\
$cmd_duration\
$character"""

[cmd_duration]
format = " in $duration "
TOML
	conque_starship_keep_status_and_duration "$file"
	grep -qxF '$status$character"""' "$file"
	refute grep -q '^right_format' "$file"
}

@test "a symlinked zshrc is replaced, its target is left alone" {
	mkdir -p "$HOME/dotfiles"
	echo "precious" >"$HOME/dotfiles/zshrc"
	for target in dotfiles/zshrc "$HOME/dotfiles/zshrc"; do
		ln -sfn "$target" "$HOME/.zshrc"
		conque_render_zshrc
		[ ! -L "$HOME/.zshrc" ]
		grep -q 'Managed by Conque' "$HOME/.zshrc"
		[ "$(cat "$HOME/dotfiles/zshrc")" = "precious" ]
	done
}

@test "a broken zshrc symlink is replaced without creating its target" {
	ln -s missing/zshrc "$HOME/.zshrc"
	conque_render_zshrc
	grep -q 'Managed by Conque' "$HOME/.zshrc"
	[ ! -e "$HOME/missing" ]
}

@test "an unchanged zshrc is rewritten without a copy or a warning" {
	mkdir -p "$(conque_state_dir)"
	conque_render_zshrc
	touch "$(conque_state_dir)/install.tsv"
	run conque_render_zshrc
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	[ -z "$(find "$HOME" -name '.zshrc.conque-saved.*')" ]
}

@test "lines added to zshrc after the install are kept in a copy, with a warning" {
	mkdir -p "$(conque_state_dir)"
	conque_render_zshrc
	touch "$(conque_state_dir)/install.tsv"
	echo 'export NVM_DIR="$HOME/.nvm"' >>"$HOME/.zshrc"
	run conque_render_zshrc
	[ "$status" -eq 0 ]
	[[ "$output" == *"zshrc.conque-saved."* ]]
	[[ "$output" == *".zshrc.local"* ]]
	grep -q NVM_DIR "$HOME"/.zshrc.conque-saved.*
	refute grep -q NVM_DIR "$HOME/.zshrc"
}

@test "an install made before the digest was recorded compares with the loader" {
	mkdir -p "$(conque_state_dir)"
	conque_render_zshrc
	touch "$(conque_state_dir)/install.tsv"
	rm "$(conque_zshrc_digest_file)"
	run conque_render_zshrc
	[ -z "$output" ]
	rm "$(conque_zshrc_digest_file)"
	echo "# added" >>"$HOME/.zshrc"
	run conque_render_zshrc
	[[ "$output" == *"zshrc.conque-saved."* ]]
}

@test "the first install keeps no copy: the backup has the original file" {
	echo "mine" >"$HOME/.zshrc"
	run conque_render_zshrc
	[ -z "$output" ]
	[ -z "$(find "$HOME" -name '.zshrc.conque-saved.*')" ]
}

# A fake zsh that answers the ZDOTDIR question like a zsh reading ~/.zshenv.
fake_zsh_with_zdotdir() { # directory
	mkdir -p "$BATS_TEST_TMPDIR/zbin"
	printf '#!/bin/sh\necho "%s"\n' "$1" >"$BATS_TEST_TMPDIR/zbin/zsh"
	chmod +x "$BATS_TEST_TMPDIR/zbin/zsh"
	PATH="$BATS_TEST_TMPDIR/zbin:$PATH"
}

@test "with ZDOTDIR the managed zshrc is the one zsh reads" {
	mkdir -p "$HOME/.config/zsh"
	fake_zsh_with_zdotdir "$HOME/.config/zsh"
	[ "$(conque_zshrc_path)" = "$HOME/.config/zsh/.zshrc" ]
	conque_render_zshrc
	grep -q 'Managed by Conque' "$HOME/.config/zsh/.zshrc"
	[ ! -e "$HOME/.zshrc" ]
}

@test "a ZDOTDIR that is not an existing absolute directory falls back to HOME" {
	for answer in "" relative/dir "$HOME/missing"; do
		fake_zsh_with_zdotdir "$answer"
		[ "$(conque_zshrc_path)" = "$HOME/.zshrc" ]
	done
}

@test "without zsh the managed zshrc is in HOME" {
	PATH="$BATS_TEST_TMPDIR/empty" run conque_zshrc_path
	[ "$output" = "$HOME/.zshrc" ]
}
