<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project
uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.4.0] - 2026-12-03

### Added

- `conque install --dry-run` (`-n`) prints what the install would do, one line per step
  (base packages, root access, backup, tools with their versions, plugins with their
  commits, theme, font, files written, login shell), then quits. It asks nothing, writes
  nothing, downloads nothing and never calls sudo.
- `maj`, a shell function that updates the whole system with the commands of the
  distribution, as numbered steps: apt, dnf, pacman, NixOS (channels or flake), then
  Flatpak and Snap when installed. `maj --dry-run` prints the steps, `maj --yes` asks
  nothing. Available with the installer and with the Home Manager module.

## [0.3.0] - 2026-12-03

### Changed

- Running `conque install` again without `--pack` or `--extensions` keeps the installed
  extensions, like it keeps the theme, instead of going back to the `essential` pack. The
  interactive rerun offers "Keep my current extensions" first and preselects them in the
  extension menu.
- Root access is checked at the start of the install, before anything is downloaded or
  modified, and the sudo password is asked there. Without root access, missing base
  packages stop the install with nothing changed; when only the login shell cannot be
  changed, the install completes and prints the `chsh` command to run.
- Running Conque as root warns that the root account itself is being configured.
- Faster shell startup: the completion dump is reused for 24 hours (or until the next
  `conque install`) instead of being checked at every start.
- The output of the package manager goes to the install log instead of the terminal; its
  last lines are shown if it fails.
- Development: the first interactive install runs with the real gum in a pseudo-terminal
  on every distribution, a scenario runs in French, CI runs weekly and on an aarch64
  runner, shellcheck covers the test files, Dependabot watches the pinned actions.
- Documentation: login shell on NixOS, what is not supported, what stays after an
  uninstall, the real list of files to touch for a new distribution or extension.

### Fixed

- The theme gallery no longer prints bold escape sequences with `NO_COLOR` or into a pipe.
- With `ZDOTDIR` set (in `~/.zshenv` for example), Conque manages `$ZDOTDIR/.zshrc`, the file
  zsh really reads. It used to write `~/.zshrc`, then fail with "zsh failed to start".
- `conque uninstall` never deletes a data directory that holds anything else than Conque
  files (a wrong `CONQUE_HOME` used to be removed whole).
- `conque uninstall` without a terminal now needs `--yes`, like `install`: it used to
  uninstall without any confirmation.
- `sh bin/conque` (dash on Debian and Ubuntu) says that Conque needs Bash instead of failing
  with "Bad substitution".
- The first interactive install no longer cancels itself after the theme choice: the
  temporary gum was deleted when the theme menu ended (regression of 0.2.0). A gum that
  cannot run is now reported as an error instead of "cancelled".
- A `~/.zshrc` that is a symbolic link (dotfiles kept elsewhere) is no longer written
  through: Conque replaces the link, the file it points to is left alone, and
  `conque uninstall` puts the link back.
- Lines added to `~/.zshrc` after the install (by the installer of another tool, for
  example) are no longer lost silently: before an update or an uninstall replaces the
  file, Conque keeps a dated copy `~/.zshrc.conque-saved.<date>` and says so.

## [0.2.0] - 2026-12-02

### Added

- Five colored themes from the Starship presets: `tokyo-night` (the new default),
  `gruvbox-rainbow`, `catppuccin-powerline`, `pastel-powerline` and `jetpack`, plus
  `minimal` (Nerd Font symbols) and `plain`. Each one has a sentence in English and French.
- Theme gallery before the theme menu: every theme with its real prompt rendered by the
  pinned Starship, then "Keep this theme?" (Yes / Review the list).
- `conque --preview-themes` shows the gallery and quits without installing or writing
  anything.
- README gallery with one picture per theme, recorded with VHS in the demo container
  (`scripts/demo.sh`).

### Changed

- The `icons` and `brackets` themes are replaced by `minimal`. Both names are still
  accepted, by the installer and the Home Manager module, with a warning; an existing
  install moves to `minimal` on the next run.
- Every theme shows the duration and the exit code of the last command: they are added
  before the prompt symbol when a preset leaves them out.
- The demo GIF uses the `tokyo-night` theme.

## [0.1.0] - 2026-12-02

### Added

- `conque install`: interactive menus with gum (pack or extension by extension, theme,
  summary, confirmation) or unattended with `--yes`, `--pack`, `--extensions`, `--theme`.
- Packs `essential`, `comfort` and `full`; themes `icons`, `brackets` and `plain`
  (Starship presets with the status module enabled).
- zsh-abbr as an individual choice only, with its non-commercial license shown in the menu
  and the README.
- Support for Debian, Ubuntu, Linux Mint (apt), Fedora (dnf) and Arch (pacman), on x86_64
  and aarch64.
- Pinned downloads verified by SHA-256 (Starship, gum, fzf, zoxide, eza, bat,
  JetBrainsMono Nerd Font) and plugins pinned by commit through antidote.
- One-time backup of `~/.zshrc` and the login shell; `conque uninstall` restores both.
- Install failures name the failed step and exit code, point to the log in
  `~/.local/state/conque/install.log` (which holds the exact failed command, variables
  replaced) and explain how to go back.
- Uninstall failures report the same details plus what was restored, what was not, the
  commands to finish by hand and where the backup is.
- A zsh left open after `conque uninstall` keeps working: if Starship, zoxide, fzf, eza
  or bat disappears, its prompt, hooks, key bindings and aliases are removed, so `cd`,
  `ls`, `cat` and Ctrl+R fall back to the plain commands; the uninstall message suggests
  `exec <shell> -l`.
- Shared history without duplicates, `mkcd`, `extract`, `~/.zshrc.local`, no network at
  shell startup.
- English and French interface, chosen from the locale.
- NixOS: Home Manager module `homeManagerModules.default` with the same packs, themes and
  plugin commits.
- Development: pinned shellcheck, shfmt and bats-core, `scripts/check.sh`, pre-commit hook,
  container tests on four distributions, `nix flake check`, CI on every pull request.
- Line coverage of `lib/` enforced at 80 % in CI, on the total of the kcov report.
- README demo (GIF) recorded with VHS from `docs/demo/demo.tape` in a throwaway container;
  `scripts/demo.sh` regenerates it with the official image pinned by digest.
- Safe updates: plugins are cloned into a staging directory and replace the installed ones
  only when every clone succeeded. A rerun without network and without a new selection
  reuses the clones at their pinned commit, the installed font and the gum kept by the last
  interactive install; only new or changed plugins need the network.
- Arch: missing packages are installed with `pacman -S --needed`, without upgrading the
  system; if that fails, Conque asks to run `sudo pacman -Syu` first.
- A failed download or extraction of the Nerd Font does not stop the install: Conque warns,
  writes the cause to the log and uses the plain theme.
- Esc or Ctrl+C in any menu (mode, pack, extensions, theme, confirmation) cancels with the
  "cancelled" message and writes nothing.
- A rerun needs no sudo when nothing is missing (`usermod` is found in `/usr/sbin` on Debian
  and Ubuntu).

[Unreleased]: https://github.com/VertOurs/conque/compare/v0.4.0...HEAD
[0.4.0]: https://github.com/VertOurs/conque/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/VertOurs/conque/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/VertOurs/conque/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/VertOurs/conque/releases/tag/v0.1.0
