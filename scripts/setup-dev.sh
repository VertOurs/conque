#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Installs the pinned developer tools into .tools/ and the git pre-commit hook.
# Every download is verified by SHA-256 (see docs/adr/0003-pinning-and-verification.md).

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly ROOT
readonly TOOLS="$ROOT/.tools"

readonly SHFMT_VERSION="3.15.0"
readonly SHELLCHECK_VERSION="0.11.0"
readonly BATS_VERSION="1.14.0"
readonly BATS_COMMIT="eb7f42f8d608ac693d7a4b67474f6714ea68cfc5"

# Digests published by GitHub for each release asset.
declare -A SHA256=(
	[shfmt - x86_64]="f2492d84c0608cccadabf7b1f94f0b669352f17c5d19ecac5f1418b6835f5e41"
	[shfmt - aarch64]="80d76b688845a088c186a33842ab92678de473535e8c4a52a8777d0c69bd435a"
	[shellcheck - x86_64]="8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198"
	[shellcheck - aarch64]="12b331c1d2db6b9eb13cfca64306b1b157a86eb69db83023e261eaa7e7c14588"
)

download() { # url dest sha256
	curl --proto '=https' --tlsv1.2 -fsSL -o "$2" "$1"
	if ! printf '%s  %s\n' "$3" "$2" | sha256sum --check --status; then
		rm -f "$2"
		echo "checksum mismatch for $1" >&2
		return 1
	fi
}

main() {
	local arch go_arch
	arch="$(uname -m)"
	case "$arch" in
	x86_64) go_arch=amd64 ;;
	aarch64) go_arch=arm64 ;;
	*)
		echo "unsupported architecture: $arch" >&2
		exit 1
		;;
	esac
	mkdir -p "$TOOLS/bin"
	TMP_DIR="$(mktemp -d)"
	trap 'rm -rf "$TMP_DIR"' EXIT

	if [[ "$("$TOOLS/bin/shfmt" --version 2>/dev/null)" != "v$SHFMT_VERSION" ]]; then
		download "https://github.com/mvdan/sh/releases/download/v$SHFMT_VERSION/shfmt_v${SHFMT_VERSION}_linux_$go_arch" \
			"$TOOLS/bin/shfmt" "${SHA256[shfmt - $arch]}"
		chmod +x "$TOOLS/bin/shfmt"
	fi

	if ! "$TOOLS/bin/shellcheck" --version 2>/dev/null | grep -q "version: $SHELLCHECK_VERSION"; then
		download "https://github.com/koalaman/shellcheck/releases/download/v$SHELLCHECK_VERSION/shellcheck-v$SHELLCHECK_VERSION.linux.$arch.tar.xz" \
			"$TMP_DIR/shellcheck.tar.xz" "${SHA256[shellcheck - $arch]}"
		tar -xJf "$TMP_DIR/shellcheck.tar.xz" -C "$TMP_DIR"
		install -m 0755 "$TMP_DIR/shellcheck-v$SHELLCHECK_VERSION/shellcheck" "$TOOLS/bin/shellcheck"
	fi

	if [[ "$(git -C "$TOOLS/bats-core" rev-parse HEAD 2>/dev/null)" != "$BATS_COMMIT" ]]; then
		rm -rf "$TOOLS/bats-core"
		git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$BATS_VERSION" \
			https://github.com/bats-core/bats-core.git "$TOOLS/bats-core"
		if [[ "$(git -C "$TOOLS/bats-core" rev-parse HEAD)" != "$BATS_COMMIT" ]]; then
			echo "bats-core v$BATS_VERSION does not match the pinned commit" >&2
			exit 1
		fi
	fi
	ln -sf ../bats-core/bin/bats "$TOOLS/bin/bats"

	if [[ -d "$ROOT/.git" ]]; then
		install -m 0755 "$ROOT/scripts/pre-commit" "$ROOT/.git/hooks/pre-commit"
	fi
	echo "Developer tools ready in $TOOLS/bin"
}

main "$@"
