#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Runs the end-to-end scenarios in throwaway containers, never on the host.
# Usage: scripts/test-distros.sh [distro...]   (default: all)
# The container engine is docker or podman; override with CONTAINER_ENGINE.

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly ROOT

declare -A IMAGES=(
	[fedora]="registry.fedoraproject.org/fedora:44"
	[debian]="docker.io/library/debian:13"
	[ubuntu]="docker.io/library/ubuntu:24.04"
	[mint]="docker.io/linuxmintd/mint22.3-amd64:latest"
	[archlinux]="docker.io/library/archlinux:latest"
)
readonly DEFAULT_DISTROS=(fedora debian ubuntu archlinux)

engine() {
	if [[ -n "${CONTAINER_ENGINE:-}" ]]; then
		printf '%s\n' "$CONTAINER_ENGINE"
	elif command -v docker >/dev/null; then
		printf 'docker\n'
	elif command -v podman >/dev/null; then
		printf 'podman\n'
	else
		echo "docker or podman is required" >&2
		return 1
	fi
}

run_distro() {
	local distro="$1" image="${IMAGES[$1]:-}"
	if [[ -z "$image" ]]; then
		echo "unknown distro: $distro (known: ${!IMAGES[*]})" >&2
		return 1
	fi
	echo "==> $distro ($image)"
	"$(engine)" run --rm --volume "$ROOT:/src:ro,z" \
		--env CONQUE_TEST_CASES="${CONQUE_TEST_CASES:-}" "$image" \
		bash /src/tests/distro/run.sh
}

main() {
	local -a distros=("$@")
	((${#distros[@]})) || distros=("${DEFAULT_DISTROS[@]}")
	local distro failed=()
	for distro in "${distros[@]}"; do
		run_distro "$distro" || failed+=("$distro")
	done
	if ((${#failed[@]})); then
		echo "Container tests failed: ${failed[*]}" >&2
		exit 1
	fi
	echo "Container tests passed: ${distros[*]}"
}

main "$@"
