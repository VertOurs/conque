# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# pacman adapter: Arch Linux and derivatives through ID_LIKE.
# Missing packages are installed from the current package database (-S, no -y):
# refreshing it without a full upgrade would be a partial upgrade, which Arch
# does not support, and upgrading the whole system is the user's decision. With
# an outdated database pacman fails ("Target not found", "Failed retrieving
# file"), so the user is asked to run `pacman -Syu` first.
# https://wiki.archlinux.org/title/System_maintenance#Partial_upgrades_are_unsupported
# https://wiki.archlinux.org/title/Pacman#Packages_cannot_be_retrieved_on_installation

conque_register_adapter pacman arch

conque_pkg_pacman_package() {
	case "$1" in
	usermod) printf 'shadow\n' ;;
	*) printf '%s\n' "$1" ;;
	esac
}

conque_pkg_pacman_install() {
	conque_run_as_root pacman -S --needed --noconfirm "$@" ||
		conque_die "$(msg error.pacman_install "$*")"
}
