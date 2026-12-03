#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Interactive flow with a fake gum that answers from a script of replies.

setup() {
	load ../helpers
	load_core
	source "$CONQUE_ROOT/lib/ui/cli.sh"
	source "$CONQUE_ROOT/lib/ui/gum.sh"
	REPLIES="$BATS_TEST_TMPDIR/replies"
	CALLS="$BATS_TEST_TMPDIR/calls"
	: >"$CALLS"
	UI_GUM="$BATS_TEST_TMPDIR/gum"
	cat >"$UI_GUM" <<'FAKE'
#!/usr/bin/env bash
# Fake gum: logs its arguments, answers choose with the next reply, confirm with CONFIRM.
printf '%s\n' "$*" >>"$CALLS"
case "$1" in
choose)
	reply="$(head -n 1 "$REPLIES")"
	sed -i 1d "$REPLIES"
	# Esc and Ctrl+C: gum prints nothing and exits with 1 or 130.
	case "$reply" in
	ESC) exit 1 ;;
	CTRL_C) exit 130 ;;
	esac
	printf '%b\n' "$reply"
	;;
confirm) exit "${CONFIRM:-0}" ;;
esac
FAKE
	chmod +x "$UI_GUM"
	export REPLIES CALLS
	ui_has_tty() { return 0; }
	# Fake pinned Starship for the previews: a preset, then a prompt naming the theme.
	UI_STARSHIP="$BATS_TEST_TMPDIR/starship"
	cat >"$UI_STARSHIP" <<'FAKE'
#!/usr/bin/env bash
case "$1" in
preset) printf 'format = "$directory$character"\n# preset %s\n' "$2" ;;
prompt)
	[[ " $* " == *" --right "* ]] && exit 0
	printf 'PROMPT[%s] in %s\n' "$(sed -n 's/^# preset //p' "$STARSHIP_CONFIG")" "${PWD##*/}"
	;;
esac
FAKE
	chmod +x "$UI_STARSHIP"
	export CONQUE_OS_RELEASE="$CONQUE_ROOT/tests/fixtures/os-release/fedora"
	conque_install() { echo "$*" >"$BATS_TEST_TMPDIR/installed"; }
}

replies() { printf '%s\n' "$@" >"$REPLIES"; }

@test "pack mode installs the chosen pack and theme after confirmation" {
	replies pack comfort plain keep
	ui_install
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "plain zsh-completions fzf fzf-tab zoxide zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search" ]
	grep -q '^confirm ' "$CALLS"
}

@test "custom mode installs the selected extensions with dependencies" {
	replies custom 'fzf-tab\nzsh-autosuggestions' tokyo-night keep
	ui_install
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "tokyo-night fzf fzf-tab zsh-autosuggestions" ]
	grep -q -- '--no-limit' "$CALLS"
}

@test "declining the summary installs nothing" {
	replies pack full tokyo-night keep
	CONFIRM=1 run ui_install
	[ "$status" -eq 0 ]
	[[ "$output" == *"nothing was changed"* ]]
	[ ! -e "$BATS_TEST_TMPDIR/installed" ]
}

@test "options given on the command line skip their menus" {
	replies
	ui_install --pack essential --theme plain
	[ "$(cut -d' ' -f1 "$BATS_TEST_TMPDIR/installed")" = "plain" ]
	refute grep -q '^choose' "$CALLS"
}

@test "menus show the explanation of each extension" {
	replies custom zsh-autosuggestions plain keep
	ui_install
	grep -q 'zsh-autosuggestions: Suggests the rest of a command' "$CALLS"
}

@test "menus follow the French locale" {
	conque_i18n_load fr
	replies pack essential plain keep
	ui_install
	grep -q 'Quel pack' "$CALLS"
	grep -q 'Appliquer ces changements' "$CALLS"
}

@test "--yes never calls gum" {
	UI_GUM="$BATS_TEST_TMPDIR/missing-gum"
	ui_install --yes --pack essential
	[ -s "$BATS_TEST_TMPDIR/installed" ]
	[ ! -s "$CALLS" ]
}

@test "without a terminal and without --yes install refuses" {
	ui_has_tty() { return 1; }
	run ui_install
	[ "$status" -eq 1 ]
	[[ "$output" == *"--yes"* ]]
}

@test "uninstall asks for confirmation when installed" {
	conque_is_installed() { return 0; }
	conque_uninstall() { touch "$BATS_TEST_TMPDIR/uninstalled"; }
	CONFIRM=1 run ui_uninstall
	[ ! -e "$BATS_TEST_TMPDIR/uninstalled" ]
	CONFIRM=0 ui_uninstall
	[ -e "$BATS_TEST_TMPDIR/uninstalled" ]
}

@test "gum is fetched once into a temporary directory" {
	UI_GUM=""
	conque_install_binary() {
		printf '#!/bin/sh\n' >"$2/$1"
		chmod +x "$2/$1"
		echo "$1" >>"$BATS_TEST_TMPDIR/fetched"
	}
	ui_gum_ensure
	ui_gum_ensure
	[ "$(cat "$BATS_TEST_TMPDIR/fetched")" = "gum" ]
	[[ "$UI_GUM" == "$UI_GUM_DIR/gum" ]]
	[[ "$UI_GUM_DIR" != "$(conque_home)"* ]]
	ui_gum_cleanup
	[ ! -e "$UI_GUM_DIR" ]
}

@test "an unsupported system is refused before any menu" {
	export CONQUE_OS_RELEASE="$CONQUE_ROOT/tests/fixtures/os-release/nixos"
	replies pack essential plain
	run ui_install
	[ "$status" -eq 1 ]
	[[ "$output" == *"Home Manager module"* ]]
	[ ! -s "$CALLS" ]
}

# Cancelling any menu: nothing installed, nothing written, the cancel message.
cancelled_cleanly() {
	[ "$status" -eq 0 ]
	[[ "$output" == *"cancelled, nothing was changed."* ]]
	[ ! -e "$BATS_TEST_TMPDIR/installed" ]
	[ ! -e "$HOME/.local/share/conque" ]
	[ ! -e "$HOME/.local/state/conque" ]
}

@test "Esc or Ctrl+C in the mode menu cancels" {
	for key in ESC CTRL_C; do
		replies "$key"
		run ui_install
		cancelled_cleanly
	done
}

@test "Esc or Ctrl+C in the pack menu cancels instead of taking the default pack" {
	for key in ESC CTRL_C; do
		replies pack "$key" tokyo-night
		run ui_install
		cancelled_cleanly
	done
}

@test "Esc or Ctrl+C in the extensions menu cancels" {
	for key in ESC CTRL_C; do
		replies custom "$key" tokyo-night
		run ui_install
		cancelled_cleanly
	done
}

@test "Esc or Ctrl+C in the theme menu cancels" {
	for key in ESC CTRL_C; do
		replies pack comfort "$key"
		run ui_install
		cancelled_cleanly
	done
}

@test "Esc or Ctrl+C on the confirmation cancels" {
	for code in 1 130; do
		replies pack comfort tokyo-night keep
		CONFIRM=$code run ui_install
		cancelled_cleanly
	done
}

@test "the cancel message follows the French locale" {
	conque_i18n_load fr
	replies pack ESC
	run ui_install
	[[ "$output" == *"annulé"* ]]
	[ ! -e "$BATS_TEST_TMPDIR/installed" ]
}

@test "a gum kept by a previous install is used without download" {
	UI_GUM=""
	dir="$(ui_gum_kept_dir)"
	mkdir -p "$dir"
	printf '#!/bin/sh\n' >"$dir/gum"
	chmod +x "$dir/gum"
	conque_binary_entry gum | cut -f2 >"$dir/.gum.sha256"
	curl() {
		echo "unexpected download" >&2
		return 22
	}
	ui_gum_ensure
	[ "$UI_GUM" = "$dir/gum" ]
}

@test "a successful interactive install keeps its verified gum" {
	UI_GUM_DIR="$BATS_TEST_TMPDIR/gumdir"
	mkdir -p "$UI_GUM_DIR"
	cp "$UI_GUM" "$UI_GUM_DIR/gum"
	replies pack comfort plain keep
	ui_install
	conque_binary_current gum "$(ui_gum_kept_dir)"
}

@test "an install with --yes keeps no gum" {
	ui_install --yes
	[ ! -e "$(ui_gum_kept_dir)" ]
}

@test "--theme icons and brackets are accepted as minimal with a warning" {
	for old in icons brackets; do
		run ui_install --yes --pack essential --theme "$old"
		[ "$status" -eq 0 ]
		[[ "$output" == *"the \"$old\" theme is replaced by \"minimal\""* ]]
		[[ "$(cat "$BATS_TEST_TMPDIR/installed")" == "minimal "* ]]
	done
}

@test "an unknown theme is refused" {
	run ui_install --yes --theme neon
	[ "$status" -eq 1 ]
	[[ "$output" == *"unknown theme: neon"* ]]
}

@test "a rerun keeps the installed theme, icons and brackets becoming minimal" {
	mkdir -p "$(conque_state_dir)"
	for old in icons brackets; do
		printf 'version\t0.1.0\ntheme\t%s\nextensions\t\n' "$old" >"$(conque_state_dir)/install.tsv"
		ui_install --yes --pack essential
		[[ "$(cat "$BATS_TEST_TMPDIR/installed")" == "minimal "* ]]
	done
	printf 'theme\tjetpack\n' >"$(conque_state_dir)/install.tsv"
	ui_install --yes --pack essential
	[[ "$(cat "$BATS_TEST_TMPDIR/installed")" == "jetpack "* ]]
}

@test "a first install without --theme uses tokyo-night" {
	ui_install --yes --pack essential
	[[ "$(cat "$BATS_TEST_TMPDIR/installed")" == "tokyo-night "* ]]
}

@test "the gallery shows the font note, then every theme with its sentence and its prompt" {
	replies pack essential tokyo-night keep
	run ui_install
	[ "$status" -eq 0 ]
	[[ "$output" == *"Squares instead of icons mean that your terminal does not use the JetBrainsMono Nerd Font yet."* ]]
	for theme in $(conque_theme_ids); do
		[[ "$output" == *"$theme"*"$(msg "theme.$theme")"* ]]
	done
	[[ "$output" == *"PROMPT[tokyo-night] in my-project"* ]]
	[[ "$output" == *"PROMPT[plain-text-symbols] in my-project"* ]]
	grep -q -- '--selected tokyo-night: ' "$CALLS"
}

@test "the chosen theme is shown again before \"Keep this theme?\"" {
	replies pack essential jetpack keep
	run ui_install
	[ "$status" -eq 0 ]
	# Gallery (once per theme) plus the chosen one again.
	[ "$(grep -c 'PROMPT\[jetpack\]' <<<"$output")" -eq 2 ]
	grep -q '^choose --header Keep this theme?' "$CALLS"
	[[ "$(cat "$BATS_TEST_TMPDIR/installed")" == "jetpack "* ]]
}

@test "\"Review the list\" shows the gallery and the menu again" {
	replies pack essential jetpack review minimal keep
	run ui_install
	[ "$status" -eq 0 ]
	[ "$(grep -c 'Squares instead of icons' <<<"$output")" -eq 2 ]
	[ "$(grep -c '^choose --header Which prompt theme?' "$CALLS")" -eq 2 ]
	[[ "$(cat "$BATS_TEST_TMPDIR/installed")" == "minimal "* ]]
}

@test "Esc or Ctrl+C on \"Keep this theme?\" cancels" {
	for key in ESC CTRL_C; do
		replies pack essential jetpack "$key"
		run ui_install
		cancelled_cleanly
	done
}

@test "the theme questions follow the French locale" {
	conque_i18n_load fr
	replies pack essential plain keep
	run ui_install
	[[ "$output" == *"Des carrés à la place des icônes"* ]]
	grep -q '^choose --header Garder ce thème ?' "$CALLS"
	grep -q 'Revoir la liste|review' "$CALLS"
}

@test "--yes shows no preview" {
	run ui_install --yes --pack essential
	[ "$status" -eq 0 ]
	[[ "$output" != *"PROMPT["* ]]
	[[ "$output" != *"Squares instead of icons"* ]]
}

@test "the previews use the installed Starship when it is the pinned one" {
	UI_STARSHIP=""
	bin="$(conque_bin_dir)"
	mkdir -p "$bin"
	printf '#!/bin/sh\n' >"$bin/starship"
	chmod +x "$bin/starship"
	conque_binary_entry starship | cut -f2 >"$bin/.starship.sha256"
	curl() {
		echo "unexpected download" >&2
		return 22
	}
	ui_starship_ensure
	[ "$UI_STARSHIP" = "$bin/starship" ]
}

@test "without an installed Starship, the previews download it into a temporary directory" {
	UI_STARSHIP=""
	conque_install_binary() {
		printf '#!/bin/sh\n' >"$2/$1"
		chmod +x "$2/$1"
	}
	ui_starship_ensure
	[[ "$UI_STARSHIP" == "$UI_STARSHIP_DIR/starship" ]]
	[[ "$UI_STARSHIP_DIR" != "$HOME"* ]]
	ui_gum_cleanup
	[ ! -e "$UI_STARSHIP_DIR" ]
}

@test "--preview-themes shows the gallery and changes nothing" {
	before="$(find "$HOME" -printf '%P %s\n' | sort)"
	for args in "install --preview-themes" "--preview-themes"; do
		: >"$CALLS"
		# shellcheck disable=SC2086 # two words on purpose
		run ui_main $args
		[ "$status" -eq 0 ]
		[[ "$output" == *"Squares instead of icons"* ]]
		[ "$(grep -c 'PROMPT\[' <<<"$output")" -eq "$(conque_theme_ids | wc -l)" ]
		[ ! -e "$BATS_TEST_TMPDIR/installed" ]
		[ ! -s "$CALLS" ]
	done
	[ "$(find "$HOME" -printf '%P %s\n' | sort)" = "$before" ]
}

@test "--preview-themes needs no terminal and no gum" {
	ui_has_tty() { return 1; }
	UI_GUM="$BATS_TEST_TMPDIR/missing-gum"
	run ui_install --preview-themes
	[ "$status" -eq 0 ]
	[[ "$output" == *"PROMPT[tokyo-night]"* ]]
}

@test "the help lists --preview-themes" {
	run ui_main --help
	[[ "$output" == *"--preview-themes"* ]]
}

@test "the version is the latest release in the changelog" {
	latest="$(sed -n 's/^## \[\([0-9][0-9.]*\)\] - .*/\1/p' "$CONQUE_ROOT/CHANGELOG.md" | head -n 1)"
	run ui_main version
	[ "$output" = "conque $latest" ]
}

# First interactive install: gum and Starship are both fetched into temporary
# directories, by the real ui_gum_ensure and ui_starship_ensure.
first_install_setup() {
	FAKE_GUM="$UI_GUM"
	FAKE_STARSHIP="$UI_STARSHIP"
	UI_GUM=""
	UI_STARSHIP=""
	conque_install_binary() {
		case "$1" in
		gum) cp "$FAKE_GUM" "$2/gum" ;;
		starship) cp "$FAKE_STARSHIP" "$2/starship" ;;
		esac
	}
}

@test "a first interactive install keeps gum until the confirmation" {
	first_install_setup
	replies pack comfort plain keep
	ui_install
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "plain zsh-completions fzf fzf-tab zoxide zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search" ]
	grep -q '^confirm ' "$CALLS"
	ui_gum_cleanup
	[ ! -e "$UI_GUM_DIR" ]
	[ ! -e "$UI_STARSHIP_DIR" ]
}

@test "a subshell does not delete the temporary gum and Starship of its parent" {
	first_install_setup
	ui_gum_ensure
	ui_starship_ensure
	(
		trap ui_gum_cleanup EXIT
		exit 0
	)
	[ -x "$UI_GUM_DIR/gum" ]
	[ -x "$UI_STARSHIP_DIR/starship" ]
}

@test "a gum that cannot run is an error, not a cancellation" {
	replies pack
	rm -f "$UI_GUM"
	run ui_install
	[ "$status" -ne 0 ]
	[[ "$output" != *"cancelled"* ]]
	[[ "$output" == *"gum could not run"* ]]
	[ ! -e "$BATS_TEST_TMPDIR/installed" ]
}

full_install_record() {
	mkdir -p "$(conque_state_dir)"
	printf 'version\t0.2.0\ntheme\tjetpack\nextensions\t%s\n' "$1" >"$(conque_state_dir)/install.tsv"
}

@test "a rerun with --yes and no choice keeps the installed extensions" {
	full_install_record "zsh-completions fzf fzf-tab zoxide eza bat zsh-autosuggestions"
	ui_install --yes
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "jetpack zsh-completions fzf fzf-tab zoxide eza bat zsh-autosuggestions" ]
}

@test "a rerun with --pack or --extensions replaces the installed extensions" {
	full_install_record "zsh-completions fzf fzf-tab zoxide eza bat"
	ui_install --yes --pack essential
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "jetpack zsh-completions zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search" ]
	# shellcheck disable=SC2034 # read by ui_install
	UI_PACK=""
	ui_install --yes --extensions bat
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "jetpack bat" ]
}

@test "an installed extension that left the catalog is dropped on a rerun" {
	full_install_record "fzf gone-extension bat"
	ui_install --yes
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "jetpack fzf bat" ]
}

@test "a first install with --yes and no choice takes the essential pack" {
	ui_install --yes
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "tokyo-night zsh-completions zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search" ]
}

@test "the interactive rerun offers to keep the current extensions first" {
	full_install_record "fzf zoxide"
	replies keep plain keep
	ui_install
	[ "$(cat "$BATS_TEST_TMPDIR/installed")" = "plain fzf zoxide" ]
	grep -q 'Keep my current extensions|keep' "$CALLS"
}

@test "a first interactive install does not offer to keep extensions" {
	replies pack essential plain keep
	ui_install
	refute grep -q '|keep Pick' "$CALLS"
	refute grep -q 'Keep my current extensions' "$CALLS"
}

@test "the extension menu preselects the installed extensions on a rerun" {
	full_install_record "fzf zoxide"
	replies custom "fzf\nzoxide" plain keep
	ui_install
	grep -q -- '--selected fzf: [^,]*,zoxide: [^,|]* fzf' "$CALLS" || grep -q -- '--selected fzf: .*,zoxide: ' "$CALLS"
	refute grep -q -- '--selected zsh-completions' "$CALLS"
}

@test "without a terminal and without --yes uninstall refuses" {
	conque_is_installed() { return 0; }
	conque_uninstall() { touch "$BATS_TEST_TMPDIR/uninstalled"; }
	ui_has_tty() { return 1; }
	run ui_uninstall
	[ "$status" -eq 1 ]
	[[ "$output" == *"uninstall --yes"* ]]
	[ ! -e "$BATS_TEST_TMPDIR/uninstalled" ]
	ui_uninstall --yes
	[ -e "$BATS_TEST_TMPDIR/uninstalled" ]
}

@test "theme names are bold on a terminal only, never with NO_COLOR" {
	run ui_show_theme plain
	[[ "$output" != *$'\033[1m'* ]]
	[[ "$output" == *"plain  No icons at all"* ]]
}

@test "the plain confirmation shows its hint in the interface language" {
	run ui_plain_confirm "Install?" <<<"y"
	[ "$status" -eq 0 ]
	[[ "$output" == *"Install? [y/N]"* ]]
	conque_i18n_load fr
	run ui_plain_confirm "Installer ?" <<<"oui"
	[ "$status" -eq 0 ]
	[[ "$output" == *"[o/N]"* ]]
	run ui_plain_confirm "Installer ?" <<<"non"
	[ "$status" -eq 1 ]
}
