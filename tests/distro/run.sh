#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Entry point inside a throwaway container, run as root. /src is the read-only repository.
# Prepares an unprivileged user with sudo, then runs the scenario as that user.
# CONQUE_TEST_CASES lists "pack:theme" pairs (default: all three packs).

set -Eeuo pipefail

readonly TEST_USER="tester"
CASES="${CONQUE_TEST_CASES:-}"
readonly CASES="${CASES:-essential:icons comfort:brackets full:plain}"

# shellcheck source=/dev/null
. /etc/os-release

echo "--- preparing $PRETTY_NAME"
case " $ID ${ID_LIKE:-} " in
*" fedora "*) dnf install -y -q sudo shadow-utils >/dev/null ;;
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
	echo "--- scenario ${case%%:*} pack, ${case#*:} theme"
	sudo -u "$TEST_USER" -H env LANG=C.UTF-8 \
		bash /src/tests/distro/scenario.sh "${case%%:*}" "${case#*:}"
done
echo "--- all scenarios passed"
