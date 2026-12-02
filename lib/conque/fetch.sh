# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Pinned downloads checked by SHA-256 before use (docs/adr/0003).

# Prints "version<TAB>sha256<TAB>url" for a binary on this architecture.
conque_binary_entry() {
	local name="$1" arch
	arch="$(conque_arch)" || return 1
	conque_table binaries.tsv | awk -F'\t' -v n="$name" -v a="$arch" \
		'$1 == n && ($4 == a || $4 == "any") { print $3 "\t" $5 "\t" $6; exit }'
}

conque_sha256_matches() { # file expected
	printf '%s  %s\n' "$2" "$1" | sha256sum --check --status
}

# Downloads a URL to a file and checks its digest. On failure the file is
# removed, an error is printed and the status is 1: the caller decides whether
# the install can go on without it.
conque_download_verified() { # url dest sha256
	local url="$1" dest="$2" sha="$3"
	if ! curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "$dest" "$url"; then
		rm -f "$dest"
		conque_error "$(msg error.download "$url")"
		return 1
	fi
	if ! conque_sha256_matches "$dest" "$sha"; then
		rm -f "$dest"
		conque_error "$(msg error.checksum "$url")"
		return 1
	fi
}

# Downloads a pinned archive, verifies it and extracts it into a directory.
# Same failure contract as conque_download_verified.
conque_fetch_archive() { # name dest_dir
	local name="$1" dest="$2" entry sha url archive
	entry="$(conque_binary_entry "$name")" || entry=""
	if [[ -z "$entry" ]]; then
		conque_error "$(msg error.no_binary "$name")"
		return 1
	fi
	IFS=$'\t' read -r _ sha url <<<"$entry"
	archive="$dest/$(basename "$url")"
	mkdir -p "$dest"
	conque_download_verified "$url" "$archive" "$sha" || return 1
	if ! tar -xf "$archive" -C "$dest"; then
		rm -f "$archive"
		conque_error "$(msg error.extract "$url")"
		return 1
	fi
	rm -f "$archive"
}

# True when a directory already holds the pinned version of an executable.
conque_binary_current() { # name bin_dir
	local entry
	entry="$(conque_binary_entry "$1")" || return 1
	[[ -n "$entry" && -x "$2/$1" && "$(cat "$2/.$1.sha256" 2>/dev/null)" == "$(cut -f2 <<<"$entry")" ]]
}

# Installs one pinned executable into a directory. Skips work if already installed.
conque_install_binary() { # name bin_dir
	local name="$1" bin_dir="$2" entry sha tmp file
	entry="$(conque_binary_entry "$name")"
	[[ -n "$entry" ]] || conque_die "$(msg error.no_binary "$name")"
	sha="$(cut -f2 <<<"$entry")"
	if conque_binary_current "$name" "$bin_dir"; then
		return 0
	fi
	tmp="$(mktemp -d)"
	# The tools are required: without them the install stops.
	if ! conque_fetch_archive "$name" "$tmp"; then
		rm -rf "$tmp"
		conque_abort
	fi
	file="$(find "$tmp" -type f -name "$name" | head -n 1)"
	if [[ -z "$file" ]]; then
		rm -rf "$tmp"
		conque_die "$(msg error.no_binary "$name")"
	fi
	mkdir -p "$bin_dir"
	install -m 0755 "$file" "$bin_dir/$name"
	printf '%s\n' "$sha" >"$bin_dir/.$name.sha256"
	rm -rf "$tmp"
}
