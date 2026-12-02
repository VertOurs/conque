<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# State

Last update: 2026-12-02.

## Done

- Milestones 0 to 5 of v1 (see `ROADMAP.md`): installer for apt, dnf and pacman
  distributions, gum interface in English and French, Home Manager module, CI green.
- Container scenarios (`scripts/test-distros.sh`) pass on Fedora 44, Debian 13,
  Ubuntu 24.04 and Arch for the three packs: install, second run, uninstall.
- `nix flake check` starts zsh in the sandbox for each pack and a custom list.

## Next

- Manual test on a real Fedora GNOME desktop (checklist in `docs/internal/RUN-REPORT.md`).
- Then the v2 items in `ROADMAP.md`.

## Known gaps

- The interactive gum flow is tested with a fake gum and the real gum flags were checked in
  a pseudo-terminal, but no automated test drives the real menus end to end.
- aarch64 downloads are pinned but only x86_64 is exercised by the tests.
- Changing from an icon theme to `plain` leaves the font installed until uninstall.
