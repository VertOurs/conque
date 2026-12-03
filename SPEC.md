<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Conque specification (v1)

## Purpose

Conque installs and configures a complete zsh, identical on every supported Linux
distribution: chosen extensions, a Starship theme, a Nerd Font for icons, and a clean way
back. It targets Linux users who want a good terminal without spending an evening on it.

## Supported systems

- apt family: Debian, Ubuntu, Linux Mint (and derivatives declaring them in `ID_LIKE`).
- Fedora (dnf).
- Arch Linux (pacman).
- NixOS: Home Manager module from the flake, no Bash installer.
- Architectures: x86_64, aarch64.

## Commands

| Command | Behaviour |
| --- | --- |
| `conque install` | Interactive (gum): pack or extension by extension, theme gallery and theme, summary, confirmation. |
| `conque install --yes [--pack P \| --extensions a,b] [--theme T]` | Same core, no questions, no gum. |
| `conque install --dry-run [same options]` | Prints what the install would do, one line per step, then quits. Asks nothing, needs no `--yes`, writes nothing (no log either), downloads nothing and never calls sudo. |
| `conque --preview-themes` | Shows every theme with its real prompt, then quits. Installs and writes nothing. |
| `conque uninstall` | Restores the backed up files and the original login shell, removes Conque files. |
| `conque version`, `conque --help` | Information. |

Defaults: pack `essential` and theme `tokyo-night` on a first install. A rerun without
`--pack` or `--extensions` keeps the installed extensions, and without `--theme` the installed
theme. Running `install` again is safe and acts as an update; it never overwrites the first
backup.

## Packs

| Pack | Extensions |
| --- | --- |
| essential | zsh-autosuggestions, zsh-syntax-highlighting, zsh-completions, zsh-history-substring-search |
| comfort | essential + fzf, fzf-tab, zoxide |
| full | comfort + eza, bat |

Choosing extensions one by one adds required dependencies (fzf-tab needs fzf).
zsh-abbr is offered only one by one, never in a pack, because of its non-commercial license.

## Themes

| Theme | Starship preset | Needs a Nerd Font |
| --- | --- | --- |
| tokyo-night | tokyo-night | yes |
| gruvbox-rainbow | gruvbox-rainbow | yes |
| catppuccin-powerline | catppuccin-powerline | yes |
| pastel-powerline | pastel-powerline | yes |
| jetpack | jetpack | yes |
| minimal | nerd-font-symbols | yes |
| plain | plain-text-symbols | no |

The `status` module is enabled on top of each preset, and a preset format that leaves out
`$cmd_duration` or `$status` gets them before its prompt symbol (or on the right when it has
none), so the prompt always shows the git branch, the duration of the last command and its
error code. The former `icons` and `brackets` themes are accepted and become `minimal` with a
warning; an install with one of them moves to `minimal` on the next run.

Before the theme menu, the interactive installer shows a gallery: each theme with its
sentence and its real prompt, rendered by the pinned Starship in a temporary git
repository with a simulated duration and error code. After the choice it shows the chosen
theme again and asks to keep it or review the list. No gallery with `--yes`. If the font cannot be installed,
Conque falls back to `plain` and says so.

## What install does

1. Detects the distribution from `/etc/os-release` and installs missing base packages.
2. On the first run only, backs up `~/.zshrc` and records the login shell.
   Everywhere in this document, `~/.zshrc` means `$ZDOTDIR/.zshrc` when `ZDOTDIR` is set.
3. Copies itself to `~/.local/share/conque/app`, downloads pinned and verified binaries into
   `~/.local/share/conque/bin`, clones antidote and the plugins at pinned commits.
4. Generates static plugin files with antidote, so starting a shell never uses the network.
5. Installs JetBrainsMono Nerd Font in `~/.local/share/fonts/conque` when the theme needs it.
6. Writes the Starship config and `~/.zshrc` (a short file that loads Conque, then
   `~/.zshrc.local` if present; Conque never writes `~/.zshrc.local`). The file is moved
   into place, never written through a symbolic link. On a rerun or an uninstall, a
   `~/.zshrc` changed since Conque wrote it is first copied to
   `~/.zshrc.conque-saved.<date>`, with a warning.
7. Checks that `zsh -i` starts, then sets zsh as the login shell. Bash files are not touched.

## Included shell settings

- Shared history across sessions, no duplicates, commands starting with a space not saved.
- Prompt with git branch, last command duration and error code.
- `extract <archive>` for common archive formats, `mkcd <dir>` to create and enter a directory.
- `maj [--dry-run] [--yes]`: full system update with the commands of the distribution, as
  numbered steps (apt: `apt update`, `apt full-upgrade`; Fedora: `dnf upgrade --refresh`;
  Arch: `pacman -Syu`; NixOS: `nixos-rebuild switch --upgrade`, or `nix flake update` and
  `nixos-rebuild switch --flake` when `/etc/nixos/flake.nix` exists; then `flatpak update`
  and `snap refresh` when installed). The package manager asks for confirmation itself;
  `maj` asks on NixOS; `--yes` skips the questions. A failed step stops the update with
  its exit code. Nothing is removed. See ADR 0007.
- No network access at shell startup.

## Out of scope

See the "Out of scope" section of `ROADMAP.md`: ideas that are not planned. Conque never
changes the terminal emulator or its font.
