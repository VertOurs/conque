#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Single source of truth for local and CI checks. Must stay under two minutes.
# Container tests live in scripts/test-distros.sh.

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly ROOT
# Coverage threshold for lib/, decided in docs/adr/0005-coverage-threshold.md.
readonly COVERAGE_MIN=80

cd "$ROOT"
export PATH="$ROOT/.tools/bin:$PATH"

failures=()

step() { printf '\n==> %s\n' "$1"; }
fail() {
	failures+=("$1")
	printf 'FAIL: %s\n' "$1"
}

require_tools() {
	local tool missing=0
	for tool in shellcheck shfmt bats; do
		if ! command -v "$tool" >/dev/null; then
			echo "missing tool: $tool (run scripts/setup-dev.sh)" >&2
			missing=1
		fi
	done
	return "$missing"
}

# Files tracked or about to be tracked, ignoring what .gitignore excludes.
repo_files() {
	git ls-files --cached --others --exclude-standard | while IFS= read -r f; do
		[[ -f "$f" ]] && printf '%s\n' "$f"
	done
}

shell_files() {
	repo_files | grep -E '\.sh$|^bin/conque$|^scripts/pre-commit$' || true
}

check_shellcheck() {
	step "shellcheck"
	local -a files
	mapfile -t files < <(shell_files)
	shellcheck --external-sources --source-path=SCRIPTDIR "${files[@]}" || fail shellcheck
}

check_shfmt() {
	step "shfmt (diff mode)"
	local -a files
	mapfile -t files < <(
		shell_files
		repo_files | grep -E '\.bats$' || true
	)
	shfmt --diff "${files[@]}" || fail shfmt
}

check_zsh_syntax() {
	step "zsh syntax"
	if ! command -v zsh >/dev/null; then
		echo "zsh not installed, skipped"
		return 0
	fi
	local f
	while IFS= read -r f; do
		zsh -n "$f" || fail "zsh syntax: $f"
	done < <(repo_files | grep -E '\.zsh$' || true)
}

check_spdx() {
	step "SPDX headers"
	local f bad=0
	while IFS= read -r f; do
		if ! grep -q 'SPDX-FileCopyrightText: 2026 Conque contributors' "$f" ||
			! grep -q 'SPDX-License-Identifier: GPL-3.0-or-later' "$f"; then
			echo "missing SPDX header: $f"
			bad=1
		fi
	done < <(repo_files | grep -E '\.(sh|bash|bats|zsh|nix|ya?ml|tsv|toml|tape)$|^bin/conque$|^scripts/pre-commit$|(^|/)Dockerfile$' || true)
	((bad == 0)) || fail spdx
}

check_architecture() {
	step "architecture (core never calls gum)"
	bats tests/architecture || fail architecture
}

check_unit() {
	step "unit tests"
	bats --jobs 1 tests/unit || fail "unit tests"
}

check_coverage() {
	step "coverage (kcov)"
	if ! command -v kcov >/dev/null; then
		echo "kcov not installed, skipped"
		return 0
	fi
	rm -rf coverage
	kcov --include-path="$ROOT/lib" coverage "$(command -v bats)" tests/unit >/dev/null 2>&1 || true
	local json percent
	json="$(find coverage -name coverage.json -path '*bats*' | head -n 1)"
	if [[ -z "$json" ]]; then
		fail "coverage report missing"
		return 0
	fi
	percent="$(sed -n 's/.*"percent_covered": *"\{0,1\}\([0-9.]*\).*/\1/p' "$json" | head -n 1)"
	echo "lib/ coverage: ${percent}% (minimum ${COVERAGE_MIN}%)"
	if ! awk -v p="$percent" -v m="$COVERAGE_MIN" 'BEGIN { exit !(p >= m) }'; then
		fail coverage
	fi
}

main() {
	require_tools
	check_shellcheck
	check_shfmt
	check_zsh_syntax
	check_spdx
	check_architecture
	check_unit
	check_coverage
	if ((${#failures[@]})); then
		printf '\nChecks failed: %s\n' "${failures[*]}"
		exit 1
	fi
	printf '\nAll checks passed.\n'
}

main "$@"
