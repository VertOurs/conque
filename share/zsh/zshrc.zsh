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

# Tools wired into the shell (hooks, key bindings, aliases), by name: path of
# the binary at startup. If one disappears while the shell is open (for example
# after "conque uninstall"), _conque_unhook_<name> removes its integration
# before the next prompt and the next command, so plain commands work again.
typeset -gA _conque_tools
autoload -Uz add-zsh-hook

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
# compinit is most of the startup time. Its full run (scan of fpath for new
# completions, security check) happens when the dump is missing, older than 24
# hours, or older than the plugin list written by "conque install"; otherwise
# the dump is loaded as it is (-C).
() {
	local dump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
	local -a fresh
	[[ -d "${dump:h}" ]] || mkdir -p "${dump:h}"
	fresh=( $dump(N.mh-24) )
	if (( ${#fresh} )) && [[ ! ${CONQUE_PLUGINS_PRE:-$dump} -nt $dump ]]; then
		compinit -C -d "$dump"
	else
		compinit -d "$dump"
		# compinit leaves an up-to-date dump untouched: mark this full run.
		touch "$dump"
	fi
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
	_conque_tools[fzf]=${commands[fzf]}
	# Back to the default zsh bindings of Ctrl+R, Ctrl+T, Alt+C and Tab.
	_conque_unhook_fzf() {
		(( ${+functions[disable-fzf-tab]} )) && disable-fzf-tab
		bindkey '^R' history-incremental-search-backward
		bindkey '^T' transpose-chars
		bindkey '^[c' capitalize-word
		bindkey '^I' expand-or-complete
	}
fi

if _conque_has zoxide && (( ${+commands[zoxide]} )); then
	eval "$(zoxide init zsh)"
	_conque_tools[zoxide]=${commands[zoxide]}
	_conque_unhook_zoxide() {
		add-zsh-hook -d chpwd __zoxide_hook
		add-zsh-hook -d precmd __zoxide_hook
		unfunction z zi 2>/dev/null
	}
fi

if _conque_has eza && (( ${+commands[eza]} )); then
	if (( CONQUE_ICONS )); then
		alias ls='eza --group-directories-first --icons=auto'
	else
		alias ls='eza --group-directories-first'
	fi
	alias ll='ls -l --git'
	alias la='ls -la --git'
	_conque_tools[eza]=${commands[eza]}
	# Only the aliases still set by Conque: ~/.zshrc.local may redefine them.
	_conque_unhook_eza() {
		[[ ${aliases[ls]:-} == eza* ]] && unalias ls
		[[ ${aliases[ll]:-} == *--git ]] && unalias ll
		[[ ${aliases[la]:-} == *--git ]] && unalias la
		return 0
	}
fi

if _conque_has bat && (( ${+commands[bat]} )); then
	alias cat='bat --paging=never --style=plain'
	_conque_tools[bat]=${commands[bat]}
	_conque_unhook_bat() {
		[[ ${aliases[cat]:-} == bat* ]] && unalias cat
		return 0
	}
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

# maj: full system update with the commands of the distribution.
source "${${(%):-%x}:A:h}/maj.zsh"

if (( ${+commands[starship]} )); then
	eval "$(starship init zsh)"
	_conque_tools[starship]=${commands[starship]}
	# The prompt calls starship by absolute path: fall back to a plain prompt.
	_conque_unhook_starship() {
		add-zsh-hook -d precmd prompt_starship_precmd
		add-zsh-hook -d preexec prompt_starship_preexec
		PROMPT='%n@%m %1~ %# '
		RPROMPT=''
	}
fi

# Runs before each prompt and each command. Aliases are expanded when a line is
# read, so they are removed at the prompt; hooks also before the command runs.
_conque_tools_guard() {
	local tool
	for tool in ${(k)_conque_tools}; do
		[[ -x ${_conque_tools[$tool]} ]] && continue
		_conque_unhook_$tool
		unset "_conque_tools[$tool]"
	done
	if (( ! ${#_conque_tools} )); then
		add-zsh-hook -d precmd _conque_tools_guard
		add-zsh-hook -d preexec _conque_tools_guard
	fi
	return 0
}
if (( ${#_conque_tools} )); then
	add-zsh-hook precmd _conque_tools_guard
	add-zsh-hook preexec _conque_tools_guard
fi

unfunction _conque_has

# Personal settings, never modified by Conque.
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
