<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Architecture

```
bin/conque              entry point: sources the modules, calls ui_main
lib/ui/                 interface layer, the only code allowed to call gum
  cli.sh                argument parsing, install plan, dispatch to the core
  gum.sh                menus, summary and confirmation (gum in a temp directory)
lib/conque/             core: no questions, no gum, plain messages on stderr
  core.sh               paths, logging, root escalation
  i18n.sh               message catalogs and language detection
  errors.sh             logs, step names and the ERR trap behind failure reports
  os.sh                 os-release parsing, adapter registry, architecture
  pkg/<manager>.sh      one adapter per package manager (apt, dnf, pacman)
  catalog.sh            packs, extensions and themes from share/*.tsv
  fetch.sh              pinned downloads verified by SHA-256
  system.sh             base packages, login shell, Nerd Font
  backup.sh             one-time backup and restore
  config.sh             antidote bundle lists, config.zsh, ~/.zshrc, Starship config
  preview.sh            theme previews: real Starship prompts in a temporary git repository
  install.sh            install and update orchestration
  plan.sh               install --dry-run: what an install would do, read-only (ADR 0006)
  uninstall.sh          restore and cleanup
share/
  extensions.tsv        extension catalog: pack, kind, source, version, pinned commit
  themes.tsv            theme id to Starship preset
  binaries.tsv          pinned downloads with SHA-256 digests
  zsh/zshrc.zsh         zsh configuration shared by the installer and the Nix module
  zsh/maj.zsh           maj, the system update function, sourced by zshrc.zsh (ADR 0007)
  i18n/{en,fr}.sh       messages
nix/                    Home Manager module, catalog reader, plugin hashes, flake checks
tests/
  unit/                 bats tests of the core and the interface (fake HOME, fake gum)
  architecture/         layering rule: the core never calls gum
  distro/               end-to-end scenarios run in containers (--yes cycle, French, real gum in a pty)
  fixtures/os-release/  os-release samples for detection tests
scripts/                check.sh, setup-dev.sh, test-distros.sh, pre-commit
```

## Install flow

```
cli.sh / gum.sh            build the plan: theme + extension ids (dependencies resolved)
      |
install.sh conque_install
  preflight                os-release -> adapter (or refuse NixOS / unknown systems)
  ensure_requirements      adapter installs missing zsh, git, curl... (sudo)
  backup_once              ~/.zshrc and login shell, first run only
  copy_app                 ~/.local/share/conque/app (so `conque` keeps working)
  sync_binaries            starship + selected tools, verified, into conque/bin
  antidote + bundle        pinned clones -> static plugins-pre.zsh / plugins.zsh
  font                     JetBrainsMono Nerd Font if the theme needs it, else plain
  render                   starship.toml, config.zsh, ~/.zshrc
  zsh check + login shell  only if an interactive zsh loads the whole configuration
```

During install and uninstall, `conque_step` names each phase and an `ERR` trap
(`conque_on_error`, in `errors.sh`) turns any failing command into a report: step,
exit code and log file (`~/.local/state/conque/<install|uninstall>.log`, written by
`conque_run_logged` through `tee`). The failed command goes to the log only, exactly as it
ran: during a logged run `set -x` traces every command to `<install|uninstall>.trace`, and
the record just before the call of the trap is the failed command (`BASH_COMMAND` only has
its source text). The trace is removed when the operation succeeds. Each operation ends the report with its own state:
`conque_install_error_tail` says whether the backup exists and how to go back;
`conque_uninstall_error_tail` lists what is back in place, what is not with the command to
finish it, and where the backup is. Uninstall removes the Conque directory, which holds the
backup, last. Errors already explained by `conque_die` are not reported twice.

At shell startup, `~/.zshrc` sources `config.zsh`, which sets a few variables and sources
`share/zsh/zshrc.zsh`. That file only reads local files: no network access.

The Nix module produces the same variables from the same catalogs and sources the same
`zshrc.zsh`; see ADR 0004.

## Layering rule

`lib/conque/` must never call gum or a `ui_` function: it receives explicit arguments and
reports with `conque_info`, `conque_warn` and `conque_die`. The interface may call anything
in the core. `tests/architecture/` enforces this.

## Extension points

- A distribution: one adapter file in `lib/conque/pkg/` (ADR 0002), plus its fixture, test
  image and documentation.
- An extension: one line in `share/extensions.tsv`, its description in both catalogs, its
  Nix hash, and its integration (if any) in `zshrc.zsh`.
- A theme: one line in `share/themes.tsv` and its description in both catalogs.

`CONTRIBUTING.md` lists every file to touch for each of them.

Decisions and their reasons are in `docs/adr/`.
