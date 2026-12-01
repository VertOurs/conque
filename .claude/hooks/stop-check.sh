#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Claude Code Stop hook for unattended runs.
#
# Keeps the agent working while scripts/check.sh fails or while unchecked
# v1 items ("- [ ] ") remain in ROADMAP.md, within a fixed time budget.
# Exit code 2 blocks the stop and sends stderr back to the agent.
#
# stop_hook_active is deliberately ignored: the time budget below and
# Claude Code's own cap (8 consecutive blocks without a tool call) already
# prevent an endless loop, and the run must go on after the first block.

set -uo pipefail

readonly BUDGET_SECONDS=$((4 * 60 * 60))
readonly START_FILE=".claude/run-started-at"

# The hook input (JSON on stdin) is not needed, but must be consumed.
cat >/dev/null

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

if [[ ! -f "$START_FILE" ]]; then
	mkdir -p "$(dirname "$START_FILE")"
	date +%s >"$START_FILE"
fi

started="$(<"$START_FILE")"
now="$(date +%s)"
if [[ ! "$started" =~ ^[0-9]+$ ]] || ((now - started >= BUDGET_SECONDS)); then
	exit 0
fi

if [[ -f scripts/check.sh ]]; then
	log="$(mktemp)"
	if ! bash scripts/check.sh >"$log" 2>&1; then
		{
			echo "scripts/check.sh is failing. Fix it before stopping. Last lines:"
			tail -n 30 "$log"
		} >&2
		rm -f "$log"
		exit 2
	fi
	rm -f "$log"
fi

if [[ -f ROADMAP.md ]] && grep -q '^- \[ \] ' ROADMAP.md; then
	echo "Unchecked v1 items remain in ROADMAP.md. Continue with the next one, in milestone order." >&2
	exit 2
fi

exit 0
