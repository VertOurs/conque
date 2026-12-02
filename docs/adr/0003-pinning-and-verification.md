<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# ADR 0003: Pinning and verifying downloads

- Status: accepted
- Date: 2026-12-02

## Context

A shell setup tool runs code in every new terminal. A compromised or silently changed
download would affect every user. Conque must never pipe a download into a shell.

## Decision

- Every binary download (Starship, gum, fzf, zoxide, eza, bat, the Nerd Font, and the
  developer tools shfmt and shellcheck) is listed with its exact version, URL and SHA-256
  digest. Runtime downloads live in `share/binaries.tsv`; developer tools in
  `scripts/setup-dev.sh`.
- Digests come from the `digest` field that GitHub publishes for each release asset, and were
  cross-checked against the upstream checksum files when they exist (gum, Starship, fzf).
- A download goes to a temporary file, is checked with `sha256sum --check`, and is only then
  extracted. A mismatch deletes the file and aborts the install.
- curl runs with `--proto '=https' --tlsv1.2 -fsSL`.
- Git dependencies (antidote, zsh plugins, bats-core) are pinned by full commit SHA. antidote
  uses its `pin:` annotation; Conque verifies the antidote checkout itself with
  `git rev-parse HEAD`.
- gum is pinned like the other binaries instead of using distribution packages: Debian and
  Ubuntu do not ship it, and the interface must behave the same everywhere.
- GitHub Actions are pinned by commit SHA, with the version in a comment.

## Pinned versions (verified 2026-12-02)

| Component | Version | Source |
| --- | --- | --- |
| gum | 2.0.2 | charmbracelet/gum releases |
| Starship | 1.27.0 | starship/starship releases (musl builds) |
| fzf | 0.75.0 | junegunn/fzf releases |
| zoxide | 0.10.0 | ajeetdsouza/zoxide releases (musl) |
| eza | 0.23.5 | eza-community/eza releases (musl x86_64, gnu aarch64) |
| bat | 0.27.0 | sharkdp/bat releases (musl) |
| JetBrainsMono Nerd Font | 3.5.1 | ryanoasis/nerd-fonts releases |
| antidote | 2.4.0 | mattmc3/antidote, commit db7fc72f |

## Consequences

- Updating a component is a reviewed one-line change with a new digest.
- Container images used for tests are referenced by tag, not digest: they are test
  infrastructure, not shipped to users.
