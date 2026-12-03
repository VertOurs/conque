<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Roadmap

## Resume here

- v0.1.0 released on 2026-12-02 (tag `v0.1.0`, GitHub release): milestones 0 to 5 done,
  manual test on a real Fedora 44 GNOME desktop, pre-release review fixed, CI green.
- v0.2.0 released on 2026-12-02 (tag `v0.2.0`, GitHub release): Starship themes with a
  preview gallery, `tokyo-night` by default.
- v0.3.0 released on 2026-12-03 (tag `v0.3.0`, GitHub release, pull requests #6 to #14):
  the fixes of the 2026-12-02 audit (interactive first install, `~/.zshrc` safety, rerun
  keeps the selection, early root check).
- 0.4.0 (2026-12-03, tag `v0.4.0`, pull requests #16 to #18): `conque install --dry-run`
  and the `maj` system update function. Manual install on a real Fedora GNOME desktop
  done by the maintainer.
- Next step: `maj` on a real NixOS, then maintenance.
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

## 0.2.0

- [x] Theme catalog from Starship presets, `tokyo-night` by default, `icons` and `brackets`
  become `minimal`
- [x] Theme gallery with real prompts and "Keep this theme?" in the interactive installer
- [x] `conque --preview-themes`
- [x] README gallery recorded with VHS
- [x] Home Manager module with the same themes and aliases
- [x] Release 0.2.0

## Out of scope

Ideas that are not planned. They stay here as a record, not as commitments.

- Profile export and import
- `doctor` command
- Notification when a long command finishes
- "Command not found" with a package suggestion
- Lightweight SSH mode
- Automatic terminal font configuration
- Startup time measured in the README
- Solus
- aerynOS
