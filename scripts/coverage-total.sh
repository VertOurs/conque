#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Prints the total line coverage from a kcov coverage.json. The file lists each
# source file with its own percent_covered, then the totals: the last value is
# the total.
set -Eeuo pipefail
percent="$(sed -n 's/.*"percent_covered": *"\{0,1\}\([0-9.]*\).*/\1/p' "$1" | tail -n 1)"
[[ -n "$percent" ]] || exit 1
printf '%s\n' "$percent"
