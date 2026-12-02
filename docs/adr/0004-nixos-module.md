<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# ADR 0004: NixOS through a Home Manager module

- Status: accepted
- Date: 2026-12-02

## Context

On NixOS, writing files into `$HOME` and downloading binaries imperatively fights the system
model: changes are lost or conflict with Home Manager. NixOS users expect a module.

## Decision

- The repository is a flake exposing `homeManagerModules.default`, with
  `programs.conque.{enable, pack, extensions, theme}`.
- The module reuses the same zsh configuration file as the Bash installer
  (`share/zsh/zshrc.zsh`): only the variables that point to plugins and features differ.
- Zsh plugins are fetched with `fetchFromGitHub` at the same commits as
  `share/extensions.tsv`, so both paths load identical plugin code. Command line tools
  (Starship, fzf, zoxide, eza, bat) come from nixpkgs, which already builds and caches them.
- The Starship preset is generated at build time with `starship preset` from nixpkgs, then
  patched exactly like the Bash installer does.
- Inputs: `nixos-26.11` and Home Manager `release-26.11`, locked in `flake.lock`.
- `nix flake check` builds one Home Manager activation package per pack and theme.
- The Bash installer refuses to run on NixOS and points to the flake.

## Consequences

- Tool versions on NixOS follow nixpkgs, not `share/binaries.tsv`. Plugin versions match.
- Uninstalling is `programs.conque.enable = false`; Home Manager handles rollback.
