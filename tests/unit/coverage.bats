#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# The coverage gate reads the total of lib/, not the first file of the report.

setup() {
	load ../helpers
}

@test "the coverage gate reads the total, not the first file" {
	run "$CONQUE_ROOT/scripts/coverage-total.sh" "$CONQUE_ROOT/tests/fixtures/kcov/coverage.json"
	[ "$status" -eq 0 ]
	[ "$output" = "68.13" ]
}

@test "a report without coverage fails" {
	echo '{}' >"$BATS_TEST_TMPDIR/empty.json"
	run "$CONQUE_ROOT/scripts/coverage-total.sh" "$BATS_TEST_TMPDIR/empty.json"
	[ "$status" -ne 0 ]
}
