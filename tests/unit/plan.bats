#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# install --dry-run: the plan of an install, with nothing written.

setup() {
	load ../helpers
	load_core
	# shellcheck source=/dev/null
	source "$CONQUE_ROOT/lib/ui/cli.sh"
	CONQUE_OS_RELEASE="$(fixture os-release/debian)"
	export CONQUE_OS_RELEASE
	export CONQUE_MACHINE=x86_64
	export CONQUE_SBIN_DIRS="$BATS_TEST_TMPDIR/no-sbin"
	export CONQUE_SHELLS_FILE="$BATS_TEST_TMPDIR/shells"
	FAKE_BIN="$BATS_TEST_TMPDIR/fakebin"
	mkdir -p "$FAKE_BIN"
	local c
	for c in zsh git curl tar gzip xz fc-cache find usermod; do
		printf '#!/bin/sh\n' >"$FAKE_BIN/$c"
		chmod +x "$FAKE_BIN/$c"
	done
	printf '%s/zsh\n' "$FAKE_BIN" >"$CONQUE_SHELLS_FILE"
	conque_login_shell() { echo /bin/bash; }
	conque_is_root() { return 1; }
	# No real zsh is asked for its ZDOTDIR.
	conque_zdotdir() { printf '%s\n' "$HOME"; }
	# Any call that would change the system fails the test.
	conque_run_as_root() {
		echo "unexpected root command: $*" >&2
		return 1
	}
	curl() {
		echo "unexpected download" >&2
		return 1
	}
}

home_listing() { find "$HOME" -printf '%P %s\n' | sort; }

plan() { PATH="$FAKE_BIN:$PATH" run ui_main install --dry-run "$@"; }

@test "a dry run on a new system lists every step and writes nothing" {
	before="$(home_listing)"
	plan --pack comfort
	[ "$status" -eq 0 ]
	[[ "${lines[0]}" == "Dry run:"*"Nothing is installed or written." ]]
	[[ "$output" == *"System: Debian GNU/Linux 13 (trixie) (package manager: apt)."* ]]
	[[ "$output" == *"Base packages: nothing to install."* ]]
	[[ "$output" == *"Root access: needed (sudo)"* ]]
	[[ "$output" == *"Backup: there is no $HOME/.zshrc to save"* ]]
	[[ "$output" == *"Tool: starship 1.27.0, downloaded from https://github.com/starship/"* ]]
	[[ "$output" == *"Tool: fzf "*"Tool: zoxide "* ]]
	[[ "$output" != *"Tool: bat"* ]]
	[[ "$output" == *"Plugin: Aloxaf/fzf-tab 1.3.0 at commit d7e0234614dbe5369fdd760907d12c0e05a4dccc."* ]]
	[[ "$output" == *"Theme: tokyo-night (Starship preset tokyo-night)."* ]]
	[[ "$output" == *"Font: JetBrainsMono Nerd Font 3.5.1, installed in "* ]]
	[[ "$output" == *"Files written: $HOME/.zshrc and the content of $HOME/.local/share/conque."* ]]
	[[ "$output" == *"Login shell: changed from /bin/bash to $FAKE_BIN/zsh."* ]]
	[[ "${lines[-1]}" == "To do it: run the same command without --dry-run." ]]
	[ "$(home_listing)" = "$before" ]
	[ ! -e "$HOME/.local/state" ]
}

@test "a dry run needs neither --yes nor a terminal, and -n is the short form" {
	plan
	[ "$status" -eq 0 ]
	PATH="$FAKE_BIN:$PATH" run ui_main install -n </dev/null
	[ "$status" -eq 0 ]
	[[ "$output" == *"Dry run:"* ]]
}

@test "a dry run names the base packages of the distribution that are missing" {
	rm "$FAKE_BIN/xz" "$FAKE_BIN/usermod"
	PATH="$FAKE_BIN" run ui_main install --dry-run
	[[ "$output" == *"Base packages to install: xz-utils passwd ca-certificates"* ]]
}

@test "a dry run says when root access is not needed" {
	conque_login_shell() { echo "$FAKE_BIN/zsh"; }
	plan
	[[ "$output" == *"Root access: not needed."* ]]
	[[ "$output" == *"Login shell: already $FAKE_BIN/zsh."* ]]
}

@test "a dry run as root says that the root account would be configured" {
	conque_is_root() { return 0; }
	plan
	[[ "$output" == *"Root access: running as root, so the root account itself ($HOME)"* ]]
}

@test "a dry run says that an existing zshrc would be saved" {
	echo "export EDITOR=vim" >"$HOME/.zshrc"
	plan
	[[ "$output" == *"Backup: $HOME/.zshrc would be saved in $HOME/.local/share/conque/state."* ]]
	[ "$(cat "$HOME/.zshrc")" = "export EDITOR=vim" ]
}

@test "a dry run on an existing install keeps its choices and shows what changes" {
	state="$(conque_state_dir)"
	bin="$(conque_bin_dir)"
	mkdir -p "$state" "$bin" "$(conque_font_dir)"
	touch "$state/backup.tsv"
	printf 'version\t0.3.0\ntheme\tplain\nextensions\tfzf bat\n' >"$state/install.tsv"
	for tool in starship fzf bat; do
		printf '#!/bin/sh\n' >"$bin/$tool"
		chmod +x "$bin/$tool"
	done
	conque_binary_entry fzf | cut -f2 >"$bin/.fzf.sha256"
	echo "old digest" >"$bin/.starship.sha256"
	conque_zshrc_content >"$HOME/.zshrc"
	echo "# added by another installer" >>"$HOME/.zshrc"
	before="$(home_listing)"

	plan
	[[ "$output" == *"Backup: already taken in $state, left as it is."* ]]
	[[ "$output" == *"Tool: fzf 0.75.0, already installed."* ]]
	[[ "$output" == *"Tool: starship 1.27.0, downloaded from "* ]]
	[[ "$output" == *"Tool: bat 0.27.0, downloaded from "* ]]
	[[ "$output" == *"Theme: plain (Starship preset plain-text-symbols)."* ]]
	[[ "$output" == *"Font: none needed by this theme."* ]]
	[[ "$output" == *"Note: $HOME/.zshrc was changed since Conque wrote it"* ]]

	plan --extensions fzf --theme minimal
	[[ "$output" == *"Tool: bat would be removed (no longer selected)."* ]]
	[[ "$output" == *"Font: JetBrainsMono Nerd Font 3.5.1, installed in "* ]]
	conque_binary_entry nerd-font | cut -f2 >"$(conque_font_dir)/.conque-font.sha256"
	plan --theme minimal
	[[ "$output" == *"Font: JetBrainsMono Nerd Font, already installed."* ]]
	rm "$(conque_font_dir)/.conque-font.sha256"
	[ "$(home_listing)" = "$before" ]
}

@test "a dry run refuses what the install refuses, with the same messages" {
	CONQUE_OS_RELEASE="$(fixture os-release/gentoo)" plan
	[ "$status" -eq 1 ]
	[[ "$output" == *"unsupported distribution: Gentoo"* ]]
	CONQUE_OS_RELEASE="$(fixture os-release/nixos)" plan
	[ "$status" -eq 1 ]
	[[ "$output" == *"Home Manager module"* ]]
	plan --pack huge
	[ "$status" -eq 1 ]
	[[ "$output" == *"unknown pack: huge"* ]]
	plan --extensions fzf,nope
	[ "$status" -eq 1 ]
	[[ "$output" == *"unknown extension: nope"* ]]
}

@test "the dry run is in French with a French locale" {
	conque_i18n_load fr
	plan --theme plain
	[[ "${lines[0]}" == "Simulation : voici ce que ferait « conque install ». Rien n'est installé ni écrit." ]]
	[[ "$output" == *"Police : aucune nécessaire pour ce thème."* ]]
}

@test "the help lists --dry-run" {
	run ui_main --help
	[[ "$output" == *"--dry-run"* ]]
}
