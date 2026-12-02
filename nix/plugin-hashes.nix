# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Nix hashes of the plugin commits pinned in share/extensions.tsv.
# Computed with `nix flake prefetch` on 2026-12-02. Update together with the TSV.
{
  zsh-completions = {
    hash = "sha256-XCSC7DyhfnxzKjtbdsu7/pyw8eoVLPdthEoFZ8rBAyo=";
  };
  fzf-tab = {
    hash = "sha256-8atbysoOyCBW2OYKmdc91x9V/Mk3eyg3hvzvhJpQ32w=";
  };
  zsh-autosuggestions = {
    hash = "sha256-vpTyYq9ZgfgdDsWzjxVAE7FZH4MALMNZIFyEOBLm5Qo=";
  };
  zsh-abbr = {
    hash = "sha256-T5dnlPXsGdFjdASAAYrV9Kc38Y+q0iM2StgNj4efVj4=";
    fetchSubmodules = true;
  };
  zsh-syntax-highlighting = {
    hash = "sha256-iJdWopZwHpSyYl5/FQXEW7gl/SrKaYDEtTH9cGP7iPo=";
  };
  zsh-history-substring-search = {
    hash = "sha256-GSEvgvgWi1rrsgikTzDXokHTROoyPRlU0FVpAoEmXG4=";
  };
}
