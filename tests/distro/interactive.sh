#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# First interactive install with the real gum, in a pseudo-terminal (script from
# util-linux): Conque is not installed, so gum and Starship are both downloaded
# into temporary directories. Enter accepts the highlighted choice of each menu
# (ready-made pack, essential, default theme, keep it, apply); it is sent every
# two seconds, and the answers typed ahead wait in the terminal for their menu.
# shellcheck disable=SC2088 # ~ only appears in messages

set -Eeuo pipefail

readonly CONQUE=/src/bin/conque
readonly DATA="$HOME/.local/share/conque"
readonly TRANSCRIPT=/tmp/interactive.typescript

fail() {
	echo "FAIL: $*" >&2
	sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' "$TRANSCRIPT" 2>/dev/null | tr -d '\r' | tail -n 30 >&2 || true
	exit 1
}
pass() { echo "ok: $*"; }

[[ ! -e "$DATA" ]] || fail "Conque must not be installed before the interactive scenario"

cd "$HOME"
for _ in $(seq 150); do
	printf '\r' 2>/dev/null || break
	sleep 2
done | script -qec "env TERM=xterm-256color $CONQUE install; echo CONQUE_STATUS=\$?" "$TRANSCRIPT" >/dev/null 2>&1 || true

grep -q 'CONQUE_STATUS=0' "$TRANSCRIPT" || fail "the interactive install exits with 0"
! grep -q 'cancelled' "$TRANSCRIPT" || fail "the interactive install is not cancelled"
grep -q 'Done\.' "$TRANSCRIPT" || fail "the interactive install reaches the end"
pass "first interactive install completes with the real gum"
grep -q 'Managed by Conque' "$HOME/.zshrc" || fail "~/.zshrc is managed by Conque"
[[ -x "$DATA/tools/gum" ]] || fail "the verified gum is kept for the next run"
pass "~/.zshrc written and gum kept"
zsh -i -c 'typeset -f mkcd >/dev/null' </dev/null >/dev/null 2>&1 || fail "zsh loads the configuration"
pass "zsh loads the configuration"

"$DATA/app/bin/conque" uninstall --yes >/dev/null 2>&1 || fail "uninstall after the interactive install"
[[ ! -e "$DATA" ]] || fail "Conque data removed"
pass "uninstall after the interactive install"
