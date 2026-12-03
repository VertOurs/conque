#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# maj with the real package manager of the image: a dry run, then a real
# update with --yes through sudo. Needs zsh (installed by the scenarios).
# shellcheck disable=SC2016 # zsh code is single-quoted on purpose

set -Eeuo pipefail

fail() {
	echo "FAIL: $*" >&2
	exit 1
}
pass() { echo "ok: $*"; }

maj() { zsh -fc 'source /src/share/zsh/maj.zsh; maj "$@"' zsh "$@"; }

# shellcheck source=/dev/null
manager="$(. /etc/os-release && echo "$ID")"
case "$manager" in
debian | ubuntu) expected='sudo apt full-upgrade -y' ;;
fedora) expected='sudo dnf upgrade --refresh -y' ;;
arch) expected='sudo pacman -Syu --noconfirm' ;;
*) fail "no expected command for $manager" ;;
esac

maj --dry-run --yes >/tmp/maj-dry.log 2>&1 || fail "maj --dry-run runs"
grep -qF "\$ $expected" /tmp/maj-dry.log || {
	cat /tmp/maj-dry.log
	fail "maj --dry-run shows: $expected"
}
pass "maj --dry-run shows the commands of the distribution"

maj --yes </dev/null >/tmp/maj.log 2>&1 || {
	tail -n 30 /tmp/maj.log
	fail "maj --yes updates the system"
}
[[ "$(tail -n 1 /tmp/maj.log)" == "maj: done." ]] || {
	tail -n 30 /tmp/maj.log
	fail "maj --yes ends with done"
}
pass "maj --yes updates the system with the real package manager"

# A second run has nothing left to do and still succeeds.
maj --yes </dev/null >/tmp/maj.log 2>&1 || fail "a second maj succeeds"
pass "a second maj succeeds"

if sudo zsh -fc 'source /src/share/zsh/maj.zsh; maj --dry-run' | grep -q 'sudo'; then
	fail "maj as root does not use sudo"
fi
pass "maj as root does not use sudo"
