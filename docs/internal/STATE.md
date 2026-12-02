<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# State

Last update: 2026-12-02.

## Done

- v1 merged into `main` (pull request #1, 2026-12-02): milestones 0 to 5 (see `ROADMAP.md`),
  installer for apt, dnf and pacman distributions, gum interface in English and French,
  Home Manager module, CI green.
- Container scenarios (`scripts/test-distros.sh`) pass on Fedora 44, Debian 13,
  Ubuntu 24.04 and Arch for the three packs: install, second run, update without network,
  uninstall.
- `nix flake check` starts zsh in the sandbox for each pack and a custom list.
- Manual test on a real Fedora 44 GNOME desktop. Its findings are fixed with tests: font
  detection with a long font list, causes in the log, font advice only when it applies, a
  zsh left open after uninstall.
- Pre-release review: plugin updates no longer break the install without network, and Conque
  no longer upgrades the whole system on Arch.

## Next

- The v2 items in `ROADMAP.md`.

## Known gaps

- The interactive gum flow is tested with a fake gum and the real gum flags were checked in
  a pseudo-terminal, but no automated test drives the real menus end to end.
- aarch64 downloads are pinned but only x86_64 is exercised by the tests.
- Changing from an icon theme to `plain` leaves the font installed until uninstall.
