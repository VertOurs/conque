<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Architecture

```
bin/conque            entry point: sources the modules, calls ui_main
lib/ui/               interface layer (the only place allowed to call gum)
  cli.sh              argument parsing, help, dispatch
lib/conque/           core, no interaction
  core.sh             paths, logging, root escalation
  i18n.sh             message catalogs and language detection
  os.sh               os-release parsing, adapter registry, architecture
  pkg/<manager>.sh    one adapter per package manager
share/
  i18n/{en,fr}.sh     messages
tests/
  unit/               bats tests of the core, isolated HOME and fake os-release
  architecture/       layering rules (core without gum)
  distro/run.sh       end-to-end scenario run inside containers
scripts/              check.sh, setup-dev.sh, test-distros.sh, pre-commit
nix/                  Home Manager module and flake checks
```

## Flow

1. `bin/conque` loads the core, the catalogs and every adapter, then the interface.
2. The interface turns arguments (or answers to gum menus) into a plan and calls the core.
3. The core detects the distribution, applies the plan and reports through plain stderr lines.

## Layering rule

`lib/conque/` must never call gum or a `ui_` function. The interface may call anything in
the core. `tests/architecture/` enforces this.

Decisions and their reasons are in `docs/adr/`.
