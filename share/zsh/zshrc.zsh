# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Conque interactive zsh configuration, shared by the Bash installer and the Nix module.
# It never touches the network. Inputs, set before sourcing this file:
#   CONQUE_FEATURES      array of enabled extension ids
#   CONQUE_ICONS         1 when a Nerd Font theme is active, 0 otherwise
#   CONQUE_PLUGINS_PRE   static antidote bundle loaded before compinit (optional)
#   CONQUE_PLUGINS       static antidote bundle loaded after compinit (optional)
#   STARSHIP_CONFIG      Starship configuration file

[[ -o interactive ]] || return 0

typeset -ga CONQUE_FEATURES
: "${CONQUE_ICONS:=0}"

_conque_has() { (( ${CONQUE_FEATURES[(Ie)$1]} )); }

# History: shared between sessions, no duplicates, space-prefixed commands not saved.
HISTFILE="${HISTFILE:-$HOME/.zsh_history}"
HISTSIZE=50000
SAVEHIST=50000
setopt extended_history share_history hist_ignore_all_dups hist_save_no_dups \
	hist_ignore_space hist_reduce_blanks
setopt interactive_comments
bindkey -e

# Plugins that only extend fpath, then completion, then the other plugins.
[[ -n "${CONQUE_PLUGINS_PRE:-}" && -r "$CONQUE_PLUGINS_PRE" ]] && source "$CONQUE_PLUGINS_PRE"
autoload -Uz compinit
() {
	local dump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
	[[ -d "${dump:h}" ]] || mkdir -p "${dump:h}"
	compinit -d "$dump"
}
[[ -n "${CONQUE_PLUGINS:-}" && -r "$CONQUE_PLUGINS" ]] && source "$CONQUE_PLUGINS"

if _conque_has zsh-history-substring-search; then
	bindkey '^[[A' history-substring-search-up
	bindkey '^[[B' history-substring-search-down
	[[ -n "${terminfo[kcuu1]:-}" ]] && bindkey "${terminfo[kcuu1]}" history-substring-search-up
	[[ -n "${terminfo[kcud1]:-}" ]] && bindkey "${terminfo[kcud1]}" history-substring-search-down
fi

if _conque_has fzf && (( ${+commands[fzf]} )); then
	source <(fzf --zsh)
fi

if _conque_has zoxide && (( ${+commands[zoxide]} )); then
	eval "$(zoxide init zsh)"
fi

if _conque_has eza && (( ${+commands[eza]} )); then
	if (( CONQUE_ICONS )); then
		alias ls='eza --group-directories-first --icons=auto'
	else
		alias ls='eza --group-directories-first'
	fi
	alias ll='ls -l --git'
	alias la='ls -la --git'
fi

if _conque_has bat && (( ${+commands[bat]} )); then
	alias cat='bat --paging=never --style=plain'
fi

# mkcd DIR: create a directory (with parents) and enter it.
mkcd() {
	if (( $# != 1 )); then
		print -u2 "usage: mkcd <directory>"
		return 2
	fi
	mkdir -p -- "$1" && builtin cd -- "$1"
}

# extract ARCHIVE...: unpack archives by extension into the current directory.
extract() {
	if (( $# == 0 )); then
		print -u2 "usage: extract <archive>..."
		return 2
	fi
	local archive rc=0
	for archive in "$@"; do
		if [[ ! -f "$archive" ]]; then
			print -u2 "extract: no such file: $archive"
			rc=1
			continue
		fi
		case "${archive:l}" in
			*.tar.gz|*.tgz|*.tar.bz2|*.tbz2|*.tar.xz|*.txz|*.tar.zst|*.tzst|*.tar)
				tar -xf "$archive" ;;
			*.zip|*.jar) unzip -q "$archive" ;;
			*.7z) 7z x "$archive" ;;
			*.rar) unrar x "$archive" ;;
			*.gz) gunzip -k "$archive" ;;
			*.bz2) bunzip2 -k "$archive" ;;
			*.xz) unxz -k "$archive" ;;
			*.zst) unzstd -q "$archive" ;;
			*.z) uncompress "$archive" ;;
			*)
				print -u2 "extract: unsupported format: $archive"
				false ;;
		esac || rc=1
	done
	return $rc
}

if (( ${+commands[starship]} )); then
	eval "$(starship init zsh)"
	# The prompt calls starship by absolute path. If it disappears (for example
	# after "conque uninstall" while this shell is still open), fall back to a
	# plain zsh prompt instead of printing an error at every prompt.
	typeset -g _conque_starship="${commands[starship]}"
	_conque_starship_guard() {
		[[ -x "$_conque_starship" ]] && return 0
		add-zsh-hook -d precmd prompt_starship_precmd
		add-zsh-hook -d preexec prompt_starship_preexec
		add-zsh-hook -d precmd _conque_starship_guard
		PROMPT='%n@%m %1~ %# '
		RPROMPT=''
	}
	autoload -Uz add-zsh-hook
	add-zsh-hook precmd _conque_starship_guard
fi

unfunction _conque_has

# Personal settings, never modified by Conque.
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
