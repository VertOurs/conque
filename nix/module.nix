# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Home Manager module for Conque (see docs/adr/0004-nixos-module.md).
# Same catalogs, plugin commits and zsh configuration as the Bash installer.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.conque;
  catalog = import ./catalog.nix { inherit lib; };
  hashes = import ./plugin-hashes.nix;

  selected = catalog.resolve (
    if cfg.extensions != null then cfg.extensions else catalog.packExtensions cfg.pack
  );
  themeId = catalog.canonicalTheme cfg.theme;
  theme = catalog.themeById themeId;

  fetchPlugin =
    extension:
    let
      parts = lib.splitString "/" extension.source;
    in
    pkgs.fetchFromGitHub (
      {
        owner = builtins.elemAt parts 0;
        repo = builtins.elemAt parts 1;
        rev = extension.pin;
        name = extension.id;
      }
      // hashes.${extension.id}
    );

  # Static plugin files, the Nix equivalent of the antidote bundles.
  loadLine =
    extension:
    let
      src = fetchPlugin extension;
      name = baseNameOf extension.source;
    in
    if extension.kind == "fpath" then
      "fpath+=(${src}/src)"
    else
      "fpath+=(${src})\nsource ${src}/${name}.plugin.zsh";

  pluginsPre = pkgs.writeText "conque-plugins-pre.zsh" (
    lib.concatMapStringsSep "\n" loadLine (lib.filter (e: e.kind == "fpath") selected) + "\n"
  );
  plugins = pkgs.writeText "conque-plugins.zsh" (
    lib.concatMapStringsSep "\n" loadLine (lib.filter (e: e.kind == "plugin") selected) + "\n"
  );

  binaries = map (e: pkgs.${e.source}) (lib.filter (e: e.kind == "bin") selected);

  # Starship preset patched with the same function as the Bash installer.
  starshipConfig =
    pkgs.runCommand "conque-starship.toml" { nativeBuildInputs = [ pkgs.starship ]; }
      ''
        export HOME="$TMPDIR"
        source ${../lib/conque/config.sh}
        starship preset ${theme.preset} > starship.toml
        conque_starship_patch starship.toml
        mv starship.toml "$out"
      '';

  initContent = ''
    typeset -ga CONQUE_FEATURES=(${lib.concatMapStringsSep " " (e: e.id) selected})
    typeset -g CONQUE_ICONS=${if theme.needsFont then "1" else "0"}
    typeset -g CONQUE_PLUGINS_PRE=${pluginsPre}
    typeset -g CONQUE_PLUGINS=${plugins}
    export STARSHIP_CONFIG=${starshipConfig}
    source ${../share/zsh}/zshrc.zsh
  '';
in
{
  options.programs.conque = {
    enable = lib.mkEnableOption "Conque, a complete zsh setup";

    pack = lib.mkOption {
      type = lib.types.enum (builtins.attrNames catalog.packRank);
      default = "essential";
      description = "Extension pack: essential, comfort or full. Ignored when `extensions` is set.";
    };

    extensions = lib.mkOption {
      type = lib.types.nullOr (lib.types.listOf (lib.types.enum catalog.extensionIds));
      default = null;
      example = [
        "zsh-autosuggestions"
        "fzf-tab"
      ];
      description = "Extensions chosen one by one. Dependencies are added automatically.";
    };

    theme = lib.mkOption {
      type = lib.types.enum (catalog.themeIds ++ catalog.formerThemeIds);
      default = "tokyo-night";
      description = "Prompt theme: tokyo-night, gruvbox-rainbow, catppuccin-powerline, pastel-powerline, jetpack, minimal (all need the Nerd Font, installed by the module) or plain. The former icons and brackets themes are accepted and become minimal, with a warning.";
    };

    resolvedTheme = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = themeId;
      description = "Theme actually used, after the former theme names are mapped.";
    };

    # Read-only, for checks and for users who want to inspect the result.
    resolvedExtensions = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      readOnly = true;
      default = map (e: e.id) selected;
      description = "Extensions actually enabled, in load order.";
    };
  };

  config = lib.mkIf cfg.enable {
    warnings = lib.optional (
      themeId != cfg.theme
    ) "programs.conque.theme: \"${cfg.theme}\" is now called \"${themeId}\".";

    home.packages = [
      pkgs.starship
    ]
    ++ binaries
    ++ lib.optional theme.needsFont pkgs.nerd-fonts.jetbrains-mono;

    fonts.fontconfig.enable = lib.mkIf theme.needsFont true;

    programs.zsh = {
      enable = true;
      # zshrc.zsh runs compinit itself, after the fpath-only plugins.
      enableCompletion = false;
      history = {
        size = 50000;
        save = 50000;
        share = true;
        ignoreAllDups = true;
        ignoreSpace = true;
        extended = true;
      };
      inherit initContent;
    };
  };
}
