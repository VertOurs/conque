<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# ADR 0007: `maj`, a system update function in the zsh configuration

- Status: accepted
- Date: 2026-12-03

## Context

Conque gives the same zsh on every distribution, but updating the system is still a
different command on each one. A single command that runs the right ones was part of the
original intent of the project. Until now the README listed it as not supported.

## Decision

- `maj` (short for "mise à jour", update in French) is a zsh function defined in
  `share/zsh/maj.zsh`, sourced by `share/zsh/zshrc.zsh`. It is therefore the same on the
  distributions handled by the installer and on NixOS through the Home Manager module. It
  is not a `conque` subcommand: the Bash application is not installed on NixOS.
- It reads `/etc/os-release` (`ID`, then `ID_LIKE`) like the installer and runs, as
  numbered steps:

  | Family | Steps |
  | --- | --- |
  | Debian, Ubuntu, Mint | `apt update`, `apt full-upgrade` |
  | Fedora | `dnf upgrade --refresh` |
  | Arch | `pacman -Syu` |
  | NixOS with `/etc/nixos/flake.nix` | `nix flake update --flake /etc/nixos`, `nixos-rebuild switch --flake /etc/nixos` |
  | NixOS without a flake | `nixos-rebuild switch --upgrade` |

  then `flatpak update` and `snap refresh` when these commands exist. `CONQUE_NIXOS_FLAKE`
  names another flake directory.
- Confirmation is left to the package manager, which shows what it will do and asks. `maj`
  passes an "assume yes" option only with `--yes`. `nixos-rebuild` never asks, so on NixOS
  `maj` asks before the first step. Nothing is removed on its own: no `autoremove`, no
  cache cleaning.
- Root commands go through `sudo`, or run directly as root. A step that fails stops the
  update; `maj` names the step and returns its exit code.
- `maj --dry-run` prints the steps and runs nothing.
- Messages are in English or French from the locale, with the two texts in the function:
  the message catalogs of the Bash application are not loaded in the shell.
- A flake directory the user can write is updated without `sudo`, so that `flake.lock`
  keeps its owner; otherwise the update goes through `sudo`.

## Consequences

- The list of distribution families exists twice: in the package adapters of the installer
  and in `maj`. A new adapter needs a line in `maj.zsh`; CONTRIBUTING says so.
- The apt, dnf and pacman paths run with the real package managers in the container
  scenarios. The NixOS paths are tested with fake commands only and were not run on a real
  NixOS: they are marked unverified in the file. Standalone Home Manager
  (`home-manager switch`) is not handled.
- Image-based systems (Fedora Silverblue, with `rpm-ostree`) are not handled and untested:
  `maj` would run `dnf` there.
- A user who already has a `maj` command or alias can redefine it in `~/.zshrc.local`,
  which is loaded last.
