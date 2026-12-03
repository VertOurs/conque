# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Shared bats setup: loads the core into the test shell with an isolated HOME.

CONQUE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export CONQUE_ROOT

load_core() {
	export HOME="$BATS_TEST_TMPDIR/home"
	export XDG_DATA_HOME="$HOME/.local/share"
	unset XDG_CONFIG_HOME XDG_CACHE_HOME CONQUE_HOME LC_ALL LC_MESSAGES
	# A ZDOTDIR of the developer must never send a test to their real zsh files.
	unset ZDOTDIR
	# Run from a git hook (pre-commit), git exports these: temporary
	# repositories in the tests must not use the index of this repository.
	unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY
	export LANG=C
	mkdir -p "$HOME"
	local module
	for module in core i18n os errors catalog fetch system backup config preview install plan uninstall; do
		# shellcheck source=/dev/null
		source "$CONQUE_ROOT/lib/conque/$module.sh"
	done
	conque_i18n_load en
	conque_load_adapters
}

fixture() { printf '%s/tests/fixtures/%s\n' "$CONQUE_ROOT" "$1"; }

# Asserts that a command fails. A bare `! command` line never fails a bats test
# unless it is the last line (set -e ignores a negated command).
refute() {
	if "$@"; then
		echo "expected to fail: $*" >&2
		return 1
	fi
}
