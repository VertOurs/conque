# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Builds a Home Manager configuration that uses the module.
{
  pkgs,
  home-manager,
  module,
}:
let
  mkHome =
    settings:
    (home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      modules = [
        module
        {
          home.username = "conque";
          home.homeDirectory = "/home/conque";
          home.stateVersion = "26.11";
          programs.conque = settings;
        }
      ];
    }).activationPackage;
in
{
  default = mkHome { enable = true; };
}
