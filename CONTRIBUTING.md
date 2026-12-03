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

`scripts/test-distros.sh [fedora|debian|ubuntu|archlinux]` runs the end-to-end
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

The core does not change, but several files do:

1. `lib/conque/pkg/<manager>.sh`: the adapter (see `dnf.sh`), with package names checked on
   the distribution itself.
2. `tests/fixtures/os-release/<id>` and a detection test in `tests/unit/os.bats`.
3. `scripts/test-distros.sh` (container image) and `tests/distro/run.sh` (how to install
   sudo there).
4. `.github/workflows/ci.yml`: the distribution in the matrix.
5. `share/zsh/maj.zsh`: the update commands of the distribution, with a test in
   `tests/unit/maj.bats` and the expected command in `tests/distro/maj.sh`.
6. `README.md` and `SPEC.md`: the list of supported systems.

## Adding an extension

1. `share/extensions.tsv`: one line; for a binary, two lines in `share/binaries.tsv`
   (x86_64 and aarch64) with the digests from the release page.
2. `share/i18n/en.sh` and `share/i18n/fr.sh`: its `ext.<id>` description, without commas.
3. `nix/plugin-hashes.nix` for a plugin.
4. `share/zsh/zshrc.zsh` if it needs wiring (aliases, key bindings), guarded like the others.
5. The expected lists in `tests/distro/scenario.sh` and `nix/checks.nix`, and the tables in
   `README.md` and `SPEC.md`.

Packs are named in `lib/conque/catalog.sh`, `lib/ui/gum.sh`, `nix/catalog.nix` and the
message catalogs: a new pack touches all of them.
