#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Full cycle as an unprivileged user with sudo: install, checks, second run, uninstall.
# Usage: scenario.sh <pack | extensions=a,b> <theme>
# shellcheck disable=SC2016,SC2088 # zsh code is single-quoted on purpose; ~ only appears in messages

set -Eeuo pipefail

readonly SELECTION="$1" THEME="$2"
# A pack name installs with --pack; "extensions=a,b" installs with --extensions.
if [[ "$SELECTION" == extensions=* ]]; then
	readonly PACK="" EXTENSIONS="${SELECTION#extensions=}"
	readonly -a INSTALL_ARGS=(--extensions "$EXTENSIONS")
else
	readonly PACK="$SELECTION" EXTENSIONS=""
	readonly -a INSTALL_ARGS=(--pack "$PACK")
fi
readonly CONQUE=/src/bin/conque
readonly DATA="$HOME/.local/share/conque"

fail() {
	echo "FAIL: $*" >&2
	exit 1
}
pass() { echo "ok: $*"; }

same_file() { [[ "$(sha256sum <"$1")" == "$(sha256sum <"$2")" ]]; }

login_shell() { getent passwd "$(id -un)" | cut -d: -f7; }

# Runs a check inside an interactive zsh, as a new terminal would.
zsh_check() { # description zsh-condition
	if zsh -i -c "$2" </dev/null >/dev/null 2>&1; then
		pass "$1"
	else
		fail "$1"
	fi
}

expected_extensions() {
	case "$PACK" in
	essential) echo "zsh-completions zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search" ;;
	comfort) echo "zsh-completions fzf fzf-tab zoxide zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search" ;;
	full) echo "zsh-completions fzf fzf-tab zoxide eza bat zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search" ;;
	"") echo "${EXTENSIONS//,/ }" ;;
	esac
}

check_log_done() {
	grep -q 'Done.' "$HOME/.local/state/conque/install.log" || fail "install log written"
	pass "install log written"
}

check_installed() {
	grep -q 'Managed by Conque' "$HOME/.zshrc" || fail "~/.zshrc is managed by Conque"
	pass "~/.zshrc written"
	[[ "$(login_shell)" == */zsh ]] || fail "login shell is zsh (got $(login_shell))"
	pass "login shell is zsh"
	same_file "$HOME/.bashrc" /tmp/bashrc.orig || fail "~/.bashrc untouched"
	pass "bash configuration untouched"
	grep -A1 '^\[status\]' "$DATA/starship.toml" | grep -q 'disabled = false' || fail "status module enabled"
	pass "starship status module enabled"

	zsh_check "features match the selection" "[[ \"\${CONQUE_FEATURES[*]}\" == '$(expected_extensions)' ]]"
	zsh_check "history settings" '[[ -o sharehistory && -o histignorealldups && -o histignorespace ]]'
	zsh_check "starship prompt" '[[ $PROMPT == *starship* ]]'
	zsh_check "mkcd and extract" '(( $+functions[mkcd] && $+functions[extract] ))'
	zsh_check "maj" '(( $+functions[maj] )) && maj --dry-run | grep -q "^maj: "'
	# A shell left open after "conque uninstall": starship is gone, the prompt must not fail.
	zsh_check "prompt survives a removed starship" '
		bin=${commands[starship]}
		mv "$bin" "$bin.off"
		errors=$(mktemp)
		{ for hook in $precmd_functions; do $hook; done; print -rP -- "$PROMPT$RPROMPT" >/dev/null; } 2>"$errors"
		mv "$bin.off" "$bin"
		[[ ! -s $errors && $PROMPT != *starship* ]]'
	zsh_check "zshrc.local loaded" '[[ $CONQUE_LOCAL_OK == 1 ]]'
	if [[ "$EXTENSIONS" == zsh-abbr ]]; then
		zsh_check "zsh-abbr loaded" '(( $+functions[abbr] ))'
		zsh_check "zsh-abbr expands an abbreviation" 'abbr add --quiet --session cq="echo conque" && [[ $(abbr expand cq) == "echo conque" ]]'
		zsh_check "only zsh-abbr is loaded" '(( ! $+functions[_zsh_autosuggest_start] && ! $+functions[_zsh_highlight] ))'
	fi
	if [[ -n "$PACK" ]]; then
		zsh_check "autosuggestions" '(( $+functions[_zsh_autosuggest_start] ))'
		zsh_check "syntax highlighting" '(( $+functions[_zsh_highlight] ))'
		zsh_check "history substring search" '(( $+functions[history-substring-search-up] ))'
		zsh_check "completions in fpath" '[[ ${(j: :)fpath} == *zsh-completions/src* ]]'
	fi
	if [[ -n "$PACK" && "$PACK" != essential ]]; then
		zsh_check "fzf" '(( $+commands[fzf] && $+widgets[fzf-history-widget] ))'
		zsh_check "fzf-tab" '(( $+functions[enable-fzf-tab] ))'
		zsh_check "zoxide" '(( $+commands[zoxide] && $+functions[z] ))'
	fi
	if [[ "$PACK" == full ]]; then
		zsh_check "eza" '(( $+commands[eza] )) && [[ $(alias ls) == *eza* ]]'
		zsh_check "bat" '(( $+commands[bat] )) && [[ $(alias cat) == *bat* ]]'
		zsh_check "zsh-abbr not in the pack" '(( ! $+functions[abbr] ))'
		# A shell left open after "conque uninstall": no error on cd, ls, cat, Ctrl+R.
		zsh /src/tests/distro/open-shell.zsh "$DATA/bin" >/tmp/open-shell.log 2>&1 || {
			cat /tmp/open-shell.log
			fail "open shell survives removed binaries"
		}
		pass "open shell survives removed binaries"
	fi
	if [[ "$THEME" == plain ]]; then
		[[ ! -d "$HOME/.local/share/fonts/conque" ]] || fail "no font for the plain theme"
		pass "no font installed for the plain theme"
	else
		ls "$HOME"/.local/share/fonts/conque/JetBrainsMonoNerdFont-*.ttf >/dev/null || fail "Nerd Font installed"
		pass "Nerd Font installed"
	fi

	# Starting a shell must not use the network: fake network tools record any call.
	local spy
	spy="$(mktemp -d)"
	for tool in curl wget git; do
		printf '#!/bin/sh\necho %s >>%s/calls\n' "$tool" "$spy" >"$spy/$tool"
		chmod +x "$spy/$tool"
	done
	PATH="$spy:$PATH" zsh -i -c 'cd /tmp; exit' </dev/null >/dev/null 2>&1 || true
	[[ ! -e "$spy/calls" ]] || fail "no network tool called at startup ($(cat "$spy/calls"))"
	pass "no network tool called at startup"
	rm -rf "$spy"

	# extract and mkcd do their job.
	local work
	work="$(mktemp -d)"
	(
		cd "$work"
		mkdir payload && echo hello >payload/file && tar -czf payload.tar.gz payload && rm -r payload
		zsh -i -c 'extract payload.tar.gz && mkcd a/b && pwd >../../where' </dev/null >/dev/null 2>&1
	)
	[[ "$(cat "$work/payload/file")" == hello ]] || fail "extract unpacks tar.gz"
	[[ "$(cat "$work/where")" == "$work/a/b" ]] || fail "mkcd enters the new directory"
	pass "extract and mkcd work"
	rm -rf "$work"
}

# --preview-themes shows every theme and writes nothing: once with the
# installed Starship, once after uninstall, with a download to a temporary
# directory. Run after the install so that curl is there on every image.
check_preview_themes() { # conque_binary description
	local before after
	before="$(find "$HOME" -printf '%P %s %T@\n' 2>/dev/null | sort)"
	"$1" --preview-themes >/tmp/preview.log 2>&1 || {
		cat /tmp/preview.log
		fail "--preview-themes runs ($2)"
	}
	after="$(find "$HOME" -printf '%P %s %T@\n' 2>/dev/null | sort)"
	[[ "$after" == "$before" ]] || {
		diff <(echo "$before") <(echo "$after") || true
		fail "--preview-themes writes nothing in HOME ($2)"
	}
	local theme
	for theme in tokyo-night gruvbox-rainbow catppuccin-powerline pastel-powerline jetpack minimal plain; do
		grep -q "$theme" /tmp/preview.log || fail "--preview-themes shows $theme ($2)"
	done
	grep -q 'my-project' /tmp/preview.log || fail "--preview-themes renders real prompts ($2)"
	pass "--preview-themes shows every theme and writes nothing ($2)"
}

# --dry-run prints the plan and writes nothing, with every download refused.
check_dry_run() { # description expected-line conque-args...
	local description="$1" expected="$2" before after
	shift 2
	before="$(find "$HOME" -printf '%P %s %T@\n' 2>/dev/null | sort)"
	https_proxy=http://127.0.0.1:9 HTTPS_PROXY=http://127.0.0.1:9 \
		"$CONQUE" install --dry-run "$@" >/tmp/dry-run.log 2>&1 </dev/null || {
			cat /tmp/dry-run.log
			fail "--dry-run runs ($description)"
		}
	after="$(find "$HOME" -printf '%P %s %T@\n' 2>/dev/null | sort)"
	[[ "$after" == "$before" ]] || {
		diff <(echo "$before") <(echo "$after") || true
		fail "--dry-run writes nothing in HOME ($description)"
	}
	grep -q '^Dry run:' /tmp/dry-run.log || fail "--dry-run prints the plan ($description)"
	grep -q "$expected" /tmp/dry-run.log || {
		cat /tmp/dry-run.log
		fail "--dry-run says: $expected ($description)"
	}
	pass "--dry-run prints the plan and writes nothing ($description)"
}

# Setup: a personal ~/.zshrc and ~/.zshrc.local that Conque must preserve.
printf '# my own zshrc\nalias hello=world\n' >"$HOME/.zshrc"
printf 'export CONQUE_LOCAL_OK=1\n' >"$HOME/.zshrc.local"
cp "$HOME/.zshrc" /tmp/zshrc.orig
cp "$HOME/.zshrc.local" /tmp/zshrc.local.orig
touch "$HOME/.bashrc"
cp "$HOME/.bashrc" /tmp/bashrc.orig
original_shell="$(login_shell)"

echo "-- dry run before the first install"
check_dry_run "new system" "Backup: $HOME/.zshrc would be saved" "${INSTALL_ARGS[@]}" --theme "$THEME"
[[ ! -e "$DATA" && ! -e "$HOME/.local/state/conque" ]] || fail "--dry-run installs nothing"
[[ "$(login_shell)" == "$original_shell" ]] || fail "--dry-run keeps the login shell"

echo "-- first install"
"$CONQUE" install "${INSTALL_ARGS[@]}" --theme "$THEME" --yes
check_log_done
check_installed

echo "-- second run (update), without options: keeps the extensions and the theme"
"$CONQUE" install --yes 2>&1 | tee /tmp/second-run.log
! grep -q 'Installing base packages' /tmp/second-run.log || fail "a second run installs no package"
pass "a second run installs no package"
check_log_done
check_installed
same_file "$DATA/state/files/0" /tmp/zshrc.orig || fail "second run keeps the original backup"
pass "second run keeps the original backup"

echo "-- dry run on the install"
check_dry_run "installed" "Tool: starship .*, already installed"
grep -q '^Backup: already taken' /tmp/dry-run.log || fail "--dry-run sees the existing backup"
grep -q '^Root access: not needed' /tmp/dry-run.log || fail "--dry-run needs no root access on an up-to-date install"
grep -q "^Theme: $THEME " /tmp/dry-run.log || fail "--dry-run keeps the installed theme"
pass "--dry-run describes the existing install"

# Downloads and clones go through a proxy that refuses every connection.
offline() { https_proxy=http://127.0.0.1:9 HTTPS_PROXY=http://127.0.0.1:9 "$@"; }

echo "-- rerun without network, same selection"
offline "$CONQUE" install "${INSTALL_ARGS[@]}" --theme "$THEME" --yes
check_log_done
! grep -q 'could not be installed' "$HOME/.local/state/conque/install.log" ||
	fail "the rerun without network keeps the theme and its font"
pass "the rerun without network keeps the theme and its font"
check_installed

echo "-- update without network that needs a new plugin"
# A plugin outside the current selection must be cloned: the update fails.
if [[ " $(expected_extensions) " == *" zsh-abbr "* ]]; then
	new_plugin=zsh-autosuggestions
else
	new_plugin=zsh-abbr
fi
# zsh without a terminal prints the same harmless notices (zle) every time:
# the shell after the failed update must print exactly what it printed before.
before="$(zsh -i -c exit </dev/null 2>&1 >/dev/null)"
if offline "$CONQUE" install --extensions "$(expected_extensions | tr ' ' ','),$new_plugin" \
	--theme "$THEME" --yes >/tmp/offline.log 2>&1; then
	fail "an update without network that needs a new plugin fails"
fi
grep -q 'Installation failed at step: zsh plugins' /tmp/offline.log || {
	cat /tmp/offline.log
	fail "an update without network fails at the plugins step"
}
pass "an update without network fails at the plugins step"
after="$(zsh -i -c exit </dev/null 2>&1 >/dev/null)"
[[ "$after" == "$before" ]] || fail "a new zsh starts without error after a failed update ($after)"
pass "a new zsh starts without error after a failed update"
grep -q 'Installation failed' "$HOME/.local/state/conque/install.log" || fail "the failed update is in the log"
! grep -q 'Command:' /tmp/offline.log || fail "the terminal report has no command"
grep -q "^Command: .*$HOME/.local/share/conque/plugins" "$HOME/.local/state/conque/install.log" ||
	fail "the log has the exact failed command"
pass "the exact failed command is only in the log"
check_installed

echo "-- theme previews"
check_preview_themes "$DATA/app/bin/conque" "installed Starship"

echo "-- uninstall (installed copy)"
"$DATA/app/bin/conque" uninstall --yes
same_file "$HOME/.zshrc" /tmp/zshrc.orig || fail "~/.zshrc restored"
pass "~/.zshrc restored"
same_file "$HOME/.zshrc.local" /tmp/zshrc.local.orig || fail "~/.zshrc.local untouched"
pass "~/.zshrc.local untouched"
[[ "$(login_shell)" == "$original_shell" ]] || fail "login shell restored (got $(login_shell))"
pass "login shell restored"
[[ ! -e "$DATA" ]] || fail "Conque data removed"
[[ ! -e "$HOME/.local/state/conque" ]] || fail "install log removed"
[[ ! -e "$HOME/.local/share/fonts/conque" ]] || fail "font removed"
pass "Conque files removed"
same_file "$HOME/.bashrc" /tmp/bashrc.orig || fail "~/.bashrc untouched after uninstall"
pass "bash configuration untouched after uninstall"

echo "-- theme previews after uninstall"
check_preview_themes "$CONQUE" "downloaded Starship"
[[ ! -e "$DATA" ]] || fail "--preview-themes installs nothing"
