<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Roadmap

## Resume here

- v1 merged into `main` (pull request #1, 2026-12-02): milestones 0 to 5 done, CI green.
- Manual test done on a real Fedora 44 GNOME desktop; its findings are fixed and covered by
  tests (see `CHANGELOG.md`).
- Pre-release review fixes: pull request #2.
- Next step: publication, then maintenance (pinned version bumps, bug fixes). No v2 is
  planned: everything Conque does is in v1.
- Details: `docs/internal/STATE.md`.

## v1

### Milestone 0: foundation

- [x] Pinned developer tools, `scripts/check.sh`, pre-commit hook
- [x] CI: checks, container matrix, `nix flake check`
- [x] Documents: CLAUDE.md, SPEC, ROADMAP, ADRs, README, CHANGELOG, CONTRIBUTING, SECURITY, architecture, state

### Milestone 1: end-to-end slice on Fedora

- [x] dnf adapter and distribution detection
- [x] Pinned binary downloads verified by SHA-256
- [x] Essential pack with antidote and Starship, generated config
- [x] Backup, uninstall and login shell restore
- [x] Container test: install, second run, uninstall on Fedora

### Milestone 2: apt and Arch

- [x] apt and pacman adapters, Linux Mint detection test
- [x] Container matrix green for the three packs

### Milestone 3: gum interface

- [x] Pinned gum, pack or per-extension menus with explanations
- [x] Theme menu, summary and confirmation, English and French

### Milestone 4: NixOS

- [x] Home Manager module with packs and themes, `nix flake check` in CI

### Milestone 5: showcase polish

- [x] README, CHANGELOG, cleanup, pull request ready for review

### Pre-release review

- [x] Manual test on Fedora 44 GNOME and its fixes
- [x] Updates without network, no system upgrade on Arch, cancellable menus
- [x] Failure reports with the exact command in the log
- [x] Animated VHS demo in the README

## Out of scope

Ideas that are not planned. They stay here as a record, not as commitments.

- Profile export and import
- Visual theme preview
- `doctor` command
- Notification when a long command finishes
- "Command not found" with a package suggestion
- Lightweight SSH mode
- Automatic terminal font configuration
- Startup time measured in the README
- Solus
- aerynOS
