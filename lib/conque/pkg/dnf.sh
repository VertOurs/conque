# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# dnf adapter: Fedora. Package names checked on Fedora 44 in a container.

conque_register_adapter dnf fedora

conque_pkg_dnf_package() {
	case "$1" in
	usermod) printf 'shadow-utils\n' ;;
	*) printf '%s\n' "$1" ;;
	esac
}

conque_pkg_dnf_install() {
	conque_run_as_root dnf install -y --setopt=install_weak_deps=False "$@"
}
