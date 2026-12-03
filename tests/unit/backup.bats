#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
	conque_login_shell() { echo /bin/bash; }
}

@test "an existing zshrc is saved with the login shell" {
	echo "mine" >"$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	[ "$(conque_original_shell)" = "/bin/bash" ]
	[ "$(cat "$(conque_state_dir)/files/0")" = "mine" ]
	grep -q $'\tpresent\t0$' "$(conque_backup_index)"
}

@test "the backup is taken only once" {
	echo "mine" >"$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	echo "conque" >"$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	[ "$(cat "$(conque_state_dir)/files/0")" = "mine" ]
}

@test "restore puts the original file back" {
	echo "mine" >"$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	echo "conque" >"$HOME/.zshrc"
	conque_restore_backup
	[ "$(cat "$HOME/.zshrc")" = "mine" ]
}

@test "restore removes a file that did not exist before" {
	conque_backup_once 2>/dev/null
	grep -q $'\tabsent\t-$' "$(conque_backup_index)"
	echo "conque" >"$HOME/.zshrc"
	conque_restore_backup
	[ ! -e "$HOME/.zshrc" ]
}

@test "an interrupted backup is taken again" {
	mkdir -p "$(conque_state_dir)"
	touch "$(conque_state_dir)/backup.tsv.partial"
	echo "mine" >"$HOME/.zshrc"
	refute conque_has_backup
	conque_backup_once 2>/dev/null
	conque_has_backup
}

@test "uninstall without install only cleans the Conque directory" {
	mkdir -p "$(conque_home)/bin"
	echo "mine" >"$HOME/.zshrc"
	run conque_uninstall
	[ "$status" -eq 0 ]
	[[ "$output" == *"not installed"* ]]
	[ ! -e "$(conque_home)" ]
	[ "$(cat "$HOME/.zshrc")" = "mine" ]
}

@test "uninstall restores files and the login shell" {
	echo "mine" >"$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	echo "conque" >"$HOME/.zshrc"
	mkdir -p "$(conque_font_dir)"
	conque_set_login_shell() { echo "$1" >"$BATS_TEST_TMPDIR/shell"; }
	run conque_uninstall
	[ "$status" -eq 0 ]
	[ "$(cat "$HOME/.zshrc")" = "mine" ]
	[ "$(cat "$BATS_TEST_TMPDIR/shell")" = "/bin/bash" ]
	[ ! -e "$(conque_home)" ]
	[ ! -e "$(conque_font_dir)" ]
}

@test "a symlinked zshrc and its target are back as they were after uninstall" {
	mkdir -p "$HOME/dotfiles"
	echo "precious" >"$HOME/dotfiles/zshrc"
	ln -s dotfiles/zshrc "$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	conque_render_zshrc
	[ "$(cat "$HOME/dotfiles/zshrc")" = "precious" ]
	conque_set_login_shell() { :; }
	run conque_uninstall
	[ "$status" -eq 0 ]
	[ "$(readlink "$HOME/.zshrc")" = "dotfiles/zshrc" ]
	[ "$(cat "$HOME/.zshrc")" = "precious" ]
}

@test "uninstall keeps a copy of a zshrc changed after the install" {
	echo "mine" >"$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	conque_render_zshrc
	touch "$(conque_state_dir)/install.tsv"
	echo "export SDKMAN_DIR=x" >>"$HOME/.zshrc"
	conque_set_login_shell() { :; }
	run conque_uninstall
	[ "$status" -eq 0 ]
	[[ "$output" == *"zshrc.conque-saved."* ]]
	[ "$(cat "$HOME/.zshrc")" = "mine" ]
	grep -q SDKMAN_DIR "$HOME"/.zshrc.conque-saved.*
}

@test "a data directory with foreign files is never deleted" {
	export CONQUE_HOME="$HOME/Documents"
	mkdir -p "$CONQUE_HOME"
	echo precious >"$CONQUE_HOME/thesis.txt"
	run conque_uninstall
	[ "$status" -eq 1 ]
	[[ "$output" == *"holds files that are not from Conque"* ]]
	[ "$(cat "$CONQUE_HOME/thesis.txt")" = "precious" ]
}

@test "an installed Conque is not removed from a directory shared with foreign files" {
	echo "mine" >"$HOME/.zshrc"
	conque_backup_once 2>/dev/null
	echo precious >"$(conque_home)/notes.txt"
	conque_set_login_shell() { :; }
	run conque_uninstall
	[ "$status" -ne 0 ]
	[ "$(cat "$(conque_home)/notes.txt")" = "precious" ]
	[ "$(cat "$HOME/.zshrc")" = "mine" ]
}
