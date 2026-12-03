<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# ADR 0006: `install --dry-run` describes, it does not simulate

- Status: accepted
- Date: 2026-12-03

## Context

Before running an installer that asks for sudo and replaces `~/.zshrc`, a careful user wants
to see what it would do. Two designs are possible: run the real install with every writing
command replaced by a print, or compute a description from the state of the system.

## Decision

- `conque install --dry-run` (`-n`) prints one line per step of the install and exits. It
  accepts the same options as `install` and refuses the same systems with the same
  messages.
- The plan is computed by its own core module (`lib/conque/plan.sh`), which only reads:
  os-release, the commands present, the Conque state files, the pinned tables in `share/`.
  It never calls a function that writes, downloads or asks for root access. The install
  code is not threaded with "if dry run" branches.
- A dry run asks no question, even on a terminal: the plan comes from the options, else
  from the current install, else from the defaults. It needs no `--yes`.
- It writes nothing at all: no log file, no state directory, no temporary gum. The font is
  looked up by the digest recorded at its install rather than with `fc-list`, which may
  write a font cache.

## Consequences

- The plan can drift from the real install when a step is added to one and not the other.
  The unit tests compare the plan with the fixtures, and the container scenario runs a dry
  run before the first install and after it, with a listing of the home directory before
  and after and every download refused.
- The plan cannot predict failures that only the real run meets (network, a mirror, a
  wrong sudo password), and it does not check that sudo would accept the user: that would
  ask for the password.
