# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Home Manager module for Conque (see docs/adr/0004-nixos-module.md).
{ config, lib, ... }:
let
  cfg = config.programs.conque;
in
{
  options.programs.conque = {
    enable = lib.mkEnableOption "Conque zsh setup";
  };

  config = lib.mkIf cfg.enable {
    programs.zsh.enable = true;
  };
}
