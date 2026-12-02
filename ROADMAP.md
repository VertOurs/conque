<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Roadmap

## Resume here

- Current milestone: 1 (Fedora end-to-end slice), code and tests committed.
- Next step: CI green on Fedora, then milestone 2 (apt and pacman adapters).
- Details: `docs/internal/STATE.md`.

## v1

### Milestone 0: foundation

- [x] Pinned developer tools, `scripts/check.sh`, pre-commit hook
- [x] CI: checks, container matrix, `nix flake check`
- [x] Documents: CLAUDE.md, SPEC, ROADMAP, ADRs, README, CHANGELOG, CONTRIBUTING, SECURITY, architecture, state

### Milestone 1: end-to-end slice on Fedora

- [ ] dnf adapter and distribution detection
- [ ] Pinned binary downloads verified by SHA-256
- [ ] Essential pack with antidote and Starship, generated config
- [ ] Backup, uninstall and login shell restore
- [ ] Container test: install, second run, uninstall on Fedora

### Milestone 2: apt and Arch

- [ ] apt and pacman adapters, Linux Mint detection test
- [ ] Container matrix green for the three packs

### Milestone 3: gum interface

- [ ] Pinned gum, pack or per-extension menus with explanations
- [ ] Theme menu, summary and confirmation, English and French

### Milestone 4: NixOS

- [ ] Home Manager module with packs and themes, `nix flake check` in CI

### Milestone 5: showcase polish

- [ ] README, CHANGELOG, cleanup, pull request ready for review

## v2

- Profile export and import
- Visual theme preview
- `doctor` command
- Notification when a long command finishes
- "Command not found" with a package suggestion
- Lightweight SSH mode
- Automatic terminal font configuration
- Animated VHS demo
- Startup time measured in the README
- Solus
- aerynOS
