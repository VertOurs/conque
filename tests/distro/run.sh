#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Entry point inside a throwaway container, run as root. /src is the read-only repository.
# Prepares an unprivileged user with sudo, then runs the scenario as that user.
# CONQUE_TEST_CASES lists "pack:theme" or "extensions=a,b:theme" pairs (default: all
# three packs, the default tokyo-night theme first, plus zsh-abbr chosen alone on
# Fedora).

set -Eeuo pipefail

readonly TEST_USER="tester"

# shellcheck source=/dev/null
. /etc/os-release

CASES="${CONQUE_TEST_CASES:-}"
if [[ -z "$CASES" ]]; then
	CASES="essential:tokyo-night comfort:minimal full:plain"
	# zsh-abbr is in no pack: cover its individual choice once, on Fedora.
	if [[ "$ID" == fedora ]]; then
		CASES+=" extensions=zsh-abbr:plain"
	fi
fi
readonly CASES

echo "--- preparing $PRETTY_NAME"
case " $ID ${ID_LIKE:-} " in
# util-linux-script provides script, the pseudo-terminal of interactive.sh.
*" fedora "*) dnf install -y -q sudo shadow-utils util-linux-script >/dev/null ;;
*" debian "* | *" ubuntu "*)
	export DEBIAN_FRONTEND=noninteractive
	apt-get update -qq >/dev/null
	apt-get install -y -qq sudo >/dev/null
	;;
*" arch "*) pacman -Syu --noconfirm --needed sudo >/dev/null ;;
*)
	echo "no test preparation for $ID" >&2
	exit 1
	;;
esac

if ! id "$TEST_USER" >/dev/null 2>&1; then
	useradd --create-home --shell /bin/bash "$TEST_USER"
fi
printf '%s ALL=(ALL) NOPASSWD: ALL\n' "$TEST_USER" >/etc/sudoers.d/conque-test
chmod 0440 /etc/sudoers.d/conque-test

for case in $CASES; do
	echo "--- scenario ${case%%:*}, ${case#*:} theme"
	sudo -u "$TEST_USER" -H env LANG=C.UTF-8 \
		bash /src/tests/distro/scenario.sh "${case%%:*}" "${case#*:}"
done
echo "--- scenario French locale"
sudo -u "$TEST_USER" -H bash /src/tests/distro/french.sh
echo "--- scenario first interactive install (real gum in a pseudo-terminal)"
sudo -u "$TEST_USER" -H env LANG=C.UTF-8 bash /src/tests/distro/interactive.sh
echo "--- scenario maj (system update with the real package manager)"
sudo -u "$TEST_USER" -H env LANG=C.UTF-8 bash /src/tests/distro/maj.sh
echo "--- all scenarios passed"
