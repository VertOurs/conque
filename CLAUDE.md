<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Working on Conque

Read before changing anything:

- What Conque does: `SPEC.md`. Where we are: `ROADMAP.md` (Resume block) and `docs/internal/STATE.md`.
- How the code is organised: `docs/ARCHITECTURE.md` and the decisions in `docs/adr/`.
- How to contribute: `CONTRIBUTING.md`.

Rules:

- Run `scripts/check.sh` and read its output before calling a task done. Container scenarios: `scripts/test-distros.sh`.
- Never run the installer on the host machine, only in throwaway containers.
- The core (`lib/conque/`) never calls gum or the interface layer; a test enforces it.
- Verify every version, package name, API or command against the official source of the day.
  If that is impossible, write `unverified` next to it.
- Every new behaviour or bug fix comes with a test. One task per commit, Conventional Commits.
- Every source file starts with the SPDX header (`SPDX-FileCopyrightText: 2026 Conque contributors`, `GPL-3.0-or-later`).
- No file in the repository is named `.zshrc`, `.bashrc` or `.profile`.
- No personal data and no secrets in the repository.
- Code, commits and docs in English. `docs/internal/RUN-REPORT.md` is in French.
