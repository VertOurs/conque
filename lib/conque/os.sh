# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Distribution detection and package adapter registry.
# Adding a distribution means adding one file in lib/conque/pkg/; see docs/adr/0002.

declare -ga CONQUE_ADAPTERS=()
declare -gA CONQUE_ADAPTER_IDS=()

# Called by each adapter file: conque_register_adapter <name> <os-release ids...>
conque_register_adapter() {
	local name="$1"
	shift
	CONQUE_ADAPTERS+=("$name")
	CONQUE_ADAPTER_IDS[$name]="$*"
}

conque_load_adapters() {
	local file
	for file in "$(conque_root)"/lib/conque/pkg/*.sh; do
		[[ -f "$file" ]] || continue
		# shellcheck source=/dev/null
		source "$file"
	done
}

conque_os_release_file() {
	printf '%s\n' "${CONQUE_OS_RELEASE:-/etc/os-release}"
}

# Reads one field of os-release without sourcing it.
conque_os_field() {
	local field="$1" line value=""
	local file
	file="$(conque_os_release_file)"
	[[ -r "$file" ]] || return 0
	while IFS= read -r line; do
		if [[ "$line" == "$field="* ]]; then
			value="${line#*=}"
			value="${value#[\"\']}"
			value="${value%[\"\']}"
		fi
	done <"$file"
	printf '%s\n' "$value"
}

# Prints the adapter matching ID first, then each ID_LIKE entry in order.
conque_detect_adapter() {
	local -a ids known
	local id adapter
	read -r -a ids <<<"$(conque_os_field ID) $(conque_os_field ID_LIKE)"
	for id in "${ids[@]}"; do
		for adapter in "${CONQUE_ADAPTERS[@]}"; do
			read -r -a known <<<"${CONQUE_ADAPTER_IDS[$adapter]}"
			if conque_contains "$id" "${known[@]}"; then
				printf '%s\n' "$adapter"
				return 0
			fi
		done
	done
	return 1
}

conque_is_nixos() {
	[[ "$(conque_os_field ID)" == "nixos" ]]
}

conque_arch() {
	local machine="${CONQUE_MACHINE:-$(uname -m)}"
	case "$machine" in
	x86_64 | amd64) printf 'x86_64\n' ;;
	aarch64 | arm64) printf 'aarch64\n' ;;
	*) return 1 ;;
	esac
}
