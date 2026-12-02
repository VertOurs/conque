#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Regenerates docs/demo/demo.gif (demo.tape) and the theme pictures in
# docs/demo/themes/ (themes.tape) with the official VHS
# image, pinned by digest, in a throwaway container. The recording only sees
# this repository (read-only) and a neutral user and host name: "demo".
# Needs podman or docker, and network access for the install shown in the demo.
set -Eeuo pipefail

# VHS v0.12.1, multi-architecture manifest list digest.
readonly VHS_IMAGE="ghcr.io/charmbracelet/vhs:v0.12.1@sha256:ea49a6a1c529be83153e88321892b5585964418f0b9055e8c1e0d732194234a3"

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
engine="${CONTAINER_ENGINE:-$(command -v podman || command -v docker || true)}"
if [[ -z "$engine" ]]; then
	echo "podman or docker is required" >&2
	exit 1
fi

# SYS_ADMIN only lets record.sh unmount the container marker file inside this
# throwaway container, so that the prompt shows no container badge.
"$engine" run --rm --hostname demo --cap-add SYS_ADMIN --entrypoint bash \
	-v "$root:/src:ro,z" -v "$root/docs/demo:/out:z" \
	"$VHS_IMAGE" /src/docs/demo/record.sh
echo "Written: docs/demo/demo.gif and docs/demo/themes/*.png"
