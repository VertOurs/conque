<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# ADR 0001: Code structure and internationalisation

- Status: accepted
- Date: 2026-12-02

## Context

Conque is a Bash program that must stay readable for contributors and testable without a
terminal. The interactive interface uses gum, but the same actions must run unattended
(`--yes`) and be covered by unit tests. The interface is bilingual (English, French) from
the first string.

## Decision

- Two layers:
  - `lib/conque/` is the core. It detects the system, plans and applies changes. It never
    calls gum and never reads from the terminal. It only reports through `conque_info`,
    `conque_warn` and `conque_die`, which write plain text to stderr.
  - `lib/ui/` is the interface. `cli.sh` parses arguments and builds an install plan;
    `gum.sh` asks the questions. Both call the core with explicit arguments.
- `tests/architecture/` fails if `lib/conque/` mentions gum or the interface layer.
- Data lives in `share/` as small tab-separated files (`extensions.tsv`, `themes.tsv`,
  `binaries.tsv`) so that versions and pins are reviewed in one place, not in code.
- Every module only defines functions; `bin/conque` sources them and calls `ui_main`.
- Messages are Bash associative arrays in `share/i18n/en.sh` and `share/i18n/fr.sh`.
  `msg <key> [args]` prints a message through `printf`. English is loaded first, so a missing
  French entry falls back to English. Tests check that both catalogs have the same keys and
  that every key used in the code exists.
- The language comes from `LC_ALL`, then `LC_MESSAGES`, then `LANG`; any `fr*` locale selects
  French, everything else English.

## Consequences

- The core can be tested by sourcing it in bats with a fake `HOME` and a fake `os-release`.
- gettext is not needed, which keeps the dependency list to Bash and coreutils.
- Adding a language means adding one catalog file and one `case` entry.
