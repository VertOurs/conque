<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project
uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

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
- Line coverage of `lib/` enforced at 80 % in CI.
- README demo (GIF) recorded with VHS from `docs/demo/demo.tape` in a throwaway container;
  `scripts/demo.sh` regenerates it with the official image pinned by digest.

### Fixed

- An update that cannot clone the plugins (no network) no longer breaks the installed
  shell: plugins are cloned into a staging directory and replace the installed ones only
  when every clone succeeded.
- Arch: Conque no longer upgrades the whole system. Missing packages are installed with
  `pacman -S --needed`; if that fails, Conque asks to run `sudo pacman -Syu` and to run it
  again.
- A failed download or extraction of the Nerd Font no longer stops the install: Conque warns,
  writes the cause to the log and uses the plain theme.
- Esc or Ctrl+C in any menu (mode, pack, extensions, theme, confirmation) cancels with the
  "cancelled" message and writes nothing; Esc in the pack menu used to pick the default pack.
- A rerun without network and without a new selection succeeds: plugins already cloned at
  their pinned commit, the installed font and the gum kept by the last interactive install
  are reused; only new or changed plugins are cloned.
- Debian and Ubuntu: `usermod` is found in `/usr/sbin` although it is not in a normal user's
  PATH, so a second run no longer installs packages with sudo.
- The CI coverage gate read the first file of the kcov report instead of the total of
  `lib/`; it now reads the total (82.9 % at this point).
