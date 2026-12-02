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
- Pre-release review (pull request #2): plugin updates no longer break the install without
  network and an unchanged rerun works offline, no system upgrade on Arch, the font falls
  back to plain on download failure, Esc and Ctrl+C cancel every menu, the exact failed
  command goes to the log, `usermod` is found in sbin on Debian, VHS demo in the README.

- Release v0.1.0 (2026-12-02): public repository, tag `v0.1.0` and GitHub release.
- 0.2.0 themes (branch `feat/themes-preview`, pull request open, not merged): seven themes
  from the Starship 1.27.0 presets, `tokyo-night` by default, `icons` and `brackets` mapped
  to `minimal`; gallery with real prompts before the theme menu (`lib/conque/preview.sh`
  renders, the interface displays); `conque --preview-themes`; README pictures from
  `docs/demo/themes.tape`; Home Manager aliases. Container scenarios run `tokyo-night` and
  check that `--preview-themes` writes nothing.

## Next

- Review and merge the 0.2.0 pull request, then date 0.2.0 in the CHANGELOG and release it.
- Maintenance: pinned version bumps (`share/binaries.tsv`,
  `share/extensions.tsv`, the Nix hashes) and bug fixes.
- Ideas not planned are listed under "Out of scope" in `ROADMAP.md`.

## Known gaps

- The interactive gum flow is tested with a fake gum and the real gum flags were checked in
  a pseudo-terminal, but no automated test drives the real menus end to end.
- aarch64 downloads are pinned but only x86_64 is exercised by the tests.
- Changing from an icon theme to `plain` leaves the font installed until uninstall.
- The gallery shows prompts with the terminal's current font: in a terminal without the
  Nerd Font, icon themes show squares (a line above the gallery says so).
