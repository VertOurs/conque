<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# ADR 0005: Coverage threshold

- Status: accepted
- Date: 2026-12-02

## Context

Line coverage of Bash is measured with kcov, which traces the shell. Some core code can only
run for real inside a container (package installation, login shell change), and those paths
are covered by `scripts/test-distros.sh`, not by the unit tests that kcov measures.

## Decision

- `scripts/check.sh` measures the line coverage of `lib/` produced by the unit tests when
  kcov is installed, and fails below **80 %**.
- kcov is not packaged for Ubuntu 24.04, so CI runs `scripts/check.sh` inside the official
  kcov image (Debian based), pinned by digest. Locally, coverage is skipped with a message
  when kcov is missing.
- The threshold is raised, never lowered, once the unit tests stabilise.

## Consequences

- The threshold started at 60 % and was raised to 80 % after v1 measured 94 %. It leaves
  room for the privileged and network paths while forcing tests on the logic (detection,
  catalog, planning, rendering, backup and restore).
