<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Contributing

Thanks for helping. Conque is small on purpose: please open an issue before a large change.

## Setup

```sh
scripts/setup-dev.sh   # pinned shellcheck, shfmt, bats-core in .tools/, plus the pre-commit hook
scripts/check.sh       # everything CI checks, in under two minutes
```

`scripts/test-distros.sh [fedora|debian|ubuntu|mint|archlinux]` runs the end-to-end
scenarios in throwaway containers (docker or podman). Never run the installer on your own
machine while developing.

## Rules

- Read `docs/ARCHITECTURE.md` first. The core (`lib/conque/`) must not call gum.
- One change per commit, [Conventional Commits](https://www.conventionalcommits.org/)
  (`feat:`, `fix:`, `docs:`, `test:`, `ci:`, `chore:`).
- Every behaviour change or bug fix comes with a test.
- New user-facing text goes in both `share/i18n/en.sh` and `share/i18n/fr.sh`.
- Every source file carries the SPDX header used across the repository.
- Bumping a pinned version: update `share/binaries.tsv` or `share/extensions.tsv` with the
  digest or commit from the official release page, and the table in ADR 0003.

## Adding a distribution

Add `lib/conque/pkg/<manager>.sh` (see `dnf.sh`), a container image in
`scripts/test-distros.sh` and a detection test. The core does not change.
