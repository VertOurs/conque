# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# apt adapter: Debian, Ubuntu, Linux Mint and other derivatives through ID_LIKE.
# Package names checked on Debian 13 and Ubuntu 24.04 in containers.

conque_register_adapter apt debian ubuntu

conque_pkg_apt_package() {
	case "$1" in
	xz) printf 'xz-utils\n' ;;
	usermod) printf 'passwd\n' ;;
	*) printf '%s\n' "$1" ;;
	esac
}

conque_pkg_apt_install() {
	conque_run_as_root env DEBIAN_FRONTEND=noninteractive apt-get update -q
	conque_run_as_root env DEBIAN_FRONTEND=noninteractive \
		apt-get install -y -q --no-install-recommends "$@"
}
