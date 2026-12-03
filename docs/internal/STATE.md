<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# State

Last update: 2026-12-03.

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
- Release v0.2.0 (2026-12-02, pull request #4, tag `v0.2.0`, GitHub release): seven themes
  from the Starship 1.27.0 presets, `tokyo-night` by default, `icons` and `brackets` mapped
  to `minimal`; gallery with real prompts before the theme menu (`lib/conque/preview.sh`
  renders, the interface displays); `conque --preview-themes`; README pictures from
  `docs/demo/themes.tape`; Home Manager aliases. Container scenarios run `tokyo-night` and
  check that `--preview-themes` writes nothing.

## Release v0.3.0 (2026-12-03, pull requests #6 to #14, tag `v0.3.0`, GitHub release)

- Fixed: the first interactive install cancelled itself in 0.2.0 (temporary gum deleted by
  an EXIT trap in a subshell); a symlinked `~/.zshrc` was written through; edits made to
  `~/.zshrc` after the install were lost; a rerun without options went back to the
  `essential` pack; missing sudo rights were found at the last step only.
- Hardening: `ZDOTDIR`, `sh bin/conque`, `uninstall` without a terminal, data directory
  with foreign files, package manager output in the log.
- Startup: completion dump reused for 24 hours (Ubuntu 24.04, full pack: 0.153 s to 0.067 s).
- Tests: real gum in a pseudo-terminal and a French run on every distribution, negated
  assertions made effective, weekly CI, aarch64 runner.

## 0.4.0 (2026-12-03, pull requests #16 to #18, tag `v0.4.0`)

- `conque install --dry-run`: the plan of an install from a read-only core module
  (`lib/conque/plan.sh`, ADR 0006).
- `maj`: system update function in `share/zsh/maj.zsh` (ADR 0007), run with the real
  package managers in the four container images.
- Manual check: interactive install on a real Fedora GNOME desktop by the maintainer on
  2026-12-03, reported fine.

## Next

- `maj` on a real NixOS (see "Known gaps").
- Not decided: Solus and aerynOS adapters (see "Out of scope" in `ROADMAP.md`).
- Maintenance: pinned version bumps (`share/binaries.tsv`,
  `share/extensions.tsv`, the Nix hashes) and bug fixes.

## Known gaps

- The NixOS steps of `maj` are tested with fake commands only, never on a real NixOS.
- The real gum is driven end to end only along the default path (Enter in every menu);
  the other menu paths are tested with a fake gum.
- aarch64 is exercised by one CI job (Debian, full pack) only.
- Packs are named in four places instead of one table (see `CONTRIBUTING.md`).
- Changing from an icon theme to `plain` leaves the font installed until uninstall.
- The gallery shows prompts with the terminal's current font: in a terminal without the
  Nerd Font, icon themes show squares (a line above the gallery says so).
