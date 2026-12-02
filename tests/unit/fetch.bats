#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later

setup() {
	load ../helpers
	load_core
	export CONQUE_MACHINE=x86_64
	# Fake curl: writes a fixed payload to the -o destination.
	curl() {
		local out=""
		while (($#)); do
			[[ "$1" == "-o" ]] && out="$2"
			shift
		done
		printf 'payload' >"$out"
	}
	PAYLOAD_SHA="$(printf 'payload' | sha256sum | cut -d' ' -f1)"
}

@test "binary entry depends on the architecture" {
	run conque_binary_entry starship
	[[ "$output" == 1.27.0$'\t'*x86_64-unknown-linux-musl.tar.gz ]]
	CONQUE_MACHINE=aarch64 run conque_binary_entry starship
	[[ "$output" == *aarch64-unknown-linux-musl.tar.gz ]]
}

@test "architecture-independent entries match any machine" {
	CONQUE_MACHINE=aarch64 run conque_binary_entry nerd-font
	[[ "$output" == *JetBrainsMono.tar.xz ]]
}

@test "every pinned download is https with a SHA-256 digest" {
	while IFS=$'\t' read -r _ _ _ _ sha url; do
		[[ "$sha" =~ ^[0-9a-f]{64}$ ]]
		[[ "$url" == https://github.com/* ]]
	done < <(conque_table binaries.tsv)
}

@test "a verified download is kept" {
	conque_download_verified https://example.invalid/file "$BATS_TEST_TMPDIR/f" "$PAYLOAD_SHA"
	[ "$(cat "$BATS_TEST_TMPDIR/f")" = "payload" ]
}

@test "a download with the wrong digest is deleted and aborts" {
	run conque_download_verified https://example.invalid/file "$BATS_TEST_TMPDIR/f" "$(printf '0%.0s' {1..64})"
	[ "$status" -eq 1 ]
	[[ "$output" == *"checksum mismatch"* ]]
	[ ! -e "$BATS_TEST_TMPDIR/f" ]
}

@test "a failed download aborts" {
	curl() { return 22; }
	run conque_download_verified https://example.invalid/file "$BATS_TEST_TMPDIR/f" "$PAYLOAD_SHA"
	[ "$status" -eq 1 ]
	[[ "$output" == *"download failed"* ]]
}

@test "an already installed binary with the same digest is not downloaded again" {
	bin="$BATS_TEST_TMPDIR/bin"
	mkdir -p "$bin"
	printf '#!/bin/sh\n' >"$bin/fzf"
	chmod +x "$bin/fzf"
	conque_binary_entry fzf | cut -f2 >"$bin/.fzf.sha256"
	curl() {
		echo "unexpected download" >&2; return 1
	}
	run conque_install_binary fzf "$bin"
	[ "$status" -eq 0 ]
}

@test "binary install extracts the named executable" {
	archive_dir="$BATS_TEST_TMPDIR/src"
	mkdir -p "$archive_dir/fzf-dir"
	printf '#!/bin/sh\necho fake fzf\n' >"$archive_dir/fzf-dir/fzf"
	tar -czf "$BATS_TEST_TMPDIR/fzf.tar.gz" -C "$archive_dir" fzf-dir
	ARCHIVE_SHA="$(sha256sum "$BATS_TEST_TMPDIR/fzf.tar.gz" | cut -d' ' -f1)"
	conque_binary_entry() { printf '0.0.0\t%s\thttps://example.invalid/fzf.tar.gz\n' "$ARCHIVE_SHA"; }
	curl() {
		local out=""
		while (($#)); do
			[[ "$1" == "-o" ]] && out="$2"
			shift
		done
		cp "$BATS_TEST_TMPDIR/fzf.tar.gz" "$out"
	}
	conque_install_binary fzf "$BATS_TEST_TMPDIR/bin"
	[ "$("$BATS_TEST_TMPDIR/bin/fzf")" = "fake fzf" ]
	[ "$(cat "$BATS_TEST_TMPDIR/bin/.fzf.sha256")" = "$ARCHIVE_SHA" ]
}
