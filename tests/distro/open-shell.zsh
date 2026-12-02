#!/usr/bin/env zsh
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# A zsh left open while the Conque binaries disappear (as after "conque
# uninstall"): drives an interactive zsh in a pseudo-terminal, removes the
# binaries, then uses cd, ls, cat and Ctrl+R. Prints the session transcript and
# fails if any error shows up or if ls, cat and Ctrl+R still use the tools.
# Usage: open-shell.zsh <conque bin directory>

zmodload zsh/zpty || exit 2
local bin=$1 out chunk work
work=$(mktemp -d)
print hello >$work/file
zpty -b shell 'TERM=xterm zsh -i'
send() { zpty -w shell "$1"; sleep 1; }
sleep 3
send "mv $bin $bin.off"
send "cd $work"
send "ls"
send "cat file"
zpty -w -n shell $'\C-r'; sleep 1
zpty -w -n shell 'hello'; sleep 1
zpty -w -n shell $'\C-g'; sleep 1
send 'print -r -- "CHECK ls=$(whence -w ls) cat=$(whence -w cat) ^R=$(bindkey "^R")"'
send 'print -r -- END-OF-SESSION'
local deadline=$(( SECONDS + 30 ))
while (( SECONDS < deadline )) && [[ $out != *$'\n'END-OF-SESSION* && $out != *$'\r'END-OF-SESSION* ]]; do
	zpty -r -t shell chunk && out+=$chunk || sleep 0.2
done
zpty -d shell
mv $bin.off $bin
rm -rf $work
print -r -- "$out"
[[ $out == *END-OF-SESSION* ]] || { print -u2 "session did not finish"; exit 1; }
if [[ ${(L)out} == *(not\ found|no\ such\ file|introuvable|non\ trouv|command-not-found)* ]]; then
	print -u2 "errors in the session"
	exit 1
fi
[[ $out == *"CHECK ls=ls: command cat=cat: command ^R=\"^R\" history-incremental-search-backward"* ]] || {
	print -u2 "ls, cat or Ctrl+R still use a removed tool"
	exit 1
}
