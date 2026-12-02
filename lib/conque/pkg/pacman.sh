# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# pacman adapter: Arch Linux and derivatives through ID_LIKE.
# Arch does not support partial upgrades, so installing also upgrades the system (-Syu).

conque_register_adapter pacman arch

conque_pkg_pacman_package() {
	case "$1" in
	usermod) printf 'shadow\n' ;;
	*) printf '%s\n' "$1" ;;
	esac
}

conque_pkg_pacman_install() {
	conque_run_as_root pacman -Syu --needed --noconfirm "$@"
}
