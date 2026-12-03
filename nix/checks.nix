# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Flake checks: one Home Manager configuration per pack, each started in an
# interactive zsh inside the build sandbox, which has no network.
{
  pkgs,
  home-manager,
  module,
}:
let
  inherit (pkgs) lib;
  mkConfiguration =
    settings:
    home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      modules = [
        module
        {
          home.username = "conque";
          home.homeDirectory = "/home/conque";
          home.stateVersion = "26.11";
          programs.conque = settings // {
            enable = true;
          };
        }
      ];
    };
  mkHome = settings: (mkConfiguration settings).activationPackage;

  # Evaluates a configuration with a former theme name: it must resolve to
  # minimal, with a warning, like the Bash installer.
  aliasCheck =
    former:
    let
      config = (mkConfiguration { theme = former; }).config;
      ok =
        config.programs.conque.resolvedTheme == "minimal"
        && builtins.any (w: lib.hasInfix "\"${former}\" is now called \"minimal\"" w) config.warnings;
    in
    pkgs.runCommand "conque-check-theme-${former}" { } (
      if ok then "touch $out" else "echo 'theme ${former} does not map to minimal'; exit 1"
    );

  # Starts zsh with the generated ~/.zshrc and runs the same checks as the containers.
  checkShell =
    name: settings: expected: extraChecks:
    let
      home = mkHome settings;
    in
    pkgs.runCommand "conque-check-${name}" { nativeBuildInputs = [ pkgs.zsh ]; } ''
      export HOME="$TMPDIR/home" TERM=dumb
      mkdir -p "$HOME"
      cp ${home}/home-files/.zshrc "$HOME/.zshrc"
      echo 'export CONQUE_LOCAL_OK=1' > "$HOME/.zshrc.local"
      export PATH="${home}/home-path/bin:$PATH"

      check() {
        if zsh -i -c "$2" </dev/null >/dev/null 2>&1; then
          echo "ok: $1"
        else
          echo "FAIL: $1"
          zsh -i -c "$2" </dev/null || true
          exit 1
        fi
      }

      check "features" '[[ "''${CONQUE_FEATURES[*]}" == "${expected}" ]]'
      check "history" '[[ -o sharehistory && -o histignorealldups && -o histignorespace ]]'
      check "starship prompt" '[[ $PROMPT == *starship* ]]'
      check "status module" 'grep -A1 "^\[status\]" "$STARSHIP_CONFIG" | grep -q "disabled = false"'
      check "mkcd and extract" '(( $+functions[mkcd] && $+functions[extract] ))'
      check "maj" '(( $+functions[maj] )) && CONQUE_OS_RELEASE=${../tests/fixtures/os-release/nixos} CONQUE_NIXOS_FLAKE=/nonexistent maj --dry-run | grep -q "nixos-rebuild switch --upgrade"'
      check "zshrc.local" '[[ $CONQUE_LOCAL_OK == 1 ]]'
      ${extraChecks}
      touch "$out"
    '';
  essentialChecks = ''
    check "autosuggestions" '(( $+functions[_zsh_autosuggest_start] ))'
    check "syntax highlighting" '(( $+functions[_zsh_highlight] ))'
    check "history substring search" '(( $+functions[history-substring-search-up] ))'
    check "completions" '[[ ''${(j: :)fpath} == *zsh-completions*/src* ]]'
  '';
in
{
  theme-icons = aliasCheck "icons";
  theme-brackets = aliasCheck "brackets";

  essential =
    checkShell "essential"
      {
        pack = "essential";
        theme = "tokyo-night";
      }
      "zsh-completions zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search"
      essentialChecks;

  comfort =
    checkShell "comfort"
      {
        pack = "comfort";
        theme = "minimal";
      }
      "zsh-completions fzf fzf-tab zoxide zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search"
      (
        essentialChecks
        + ''
          check "fzf-tab" '(( $+functions[enable-fzf-tab] ))'
          check "zoxide" '(( $+functions[z] ))'
        ''
      );

  full =
    checkShell "full"
      {
        pack = "full";
        theme = "plain";
      }
      "zsh-completions fzf fzf-tab zoxide eza bat zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search"
      (
        essentialChecks
        + ''
          check "eza" '[[ $(alias ls) == *eza* ]]'
          check "bat" '[[ $(alias cat) == *bat* ]]'
          check "zsh-abbr not in the pack" '(( ! $+functions[abbr] ))'
        ''
      );

  custom =
    checkShell "custom"
      {
        extensions = [
          "fzf-tab"
          "zsh-autosuggestions"
          "zsh-abbr"
        ];
        theme = "plain";
      }
      "fzf fzf-tab zsh-autosuggestions zsh-abbr"
      ''
        check "fzf-tab" '(( $+functions[enable-fzf-tab] ))'
        check "autosuggestions" '(( $+functions[_zsh_autosuggest_start] ))'
        check "zsh-abbr" '(( $+functions[abbr] ))'
      '';
}
