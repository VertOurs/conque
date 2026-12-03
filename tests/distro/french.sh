#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# The French interface end to end: install and uninstall with a French locale.
# The locale does not need to be generated on the system: Conque only reads
# the variable.

set -Eeuo pipefail

readonly CONQUE=/src/bin/conque
readonly DATA="$HOME/.local/share/conque"

fail() {
	echo "FAIL: $*" >&2
	exit 1
}
pass() { echo "ok: $*"; }

export LANG=fr_FR.UTF-8
unset LC_ALL LC_MESSAGES

"$CONQUE" install --pack essential --theme plain --yes >/tmp/french.log 2>&1 || {
	cat /tmp/french.log
	fail "install with a French locale"
}
grep -q 'Système détecté' /tmp/french.log || fail "the detection message is in French"
grep -q 'Terminé\.' /tmp/french.log || fail "the final message is in French"
! grep -qE 'Detected|Done\.' /tmp/french.log || fail "no English message with a French locale"
pass "install speaks French"

"$DATA/app/bin/conque" uninstall --yes >/tmp/french.log 2>&1 || {
	cat /tmp/french.log
	fail "uninstall with a French locale"
}
grep -q 'configuration précédente restaurée' /tmp/french.log || fail "the uninstall message is in French"
[[ ! -e "$DATA" ]] || fail "Conque data removed"
pass "uninstall speaks French"
