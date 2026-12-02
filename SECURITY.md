<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Security policy

## Supported versions

Only the latest release receives fixes.

## Reporting a vulnerability

Please use GitHub private vulnerability reporting
(Security tab, "Report a vulnerability") on this repository. Do not open a public issue.
You should get a first answer within a week.

## Design choices that matter for security

- No `curl | sh`: every downloaded binary is checked against a pinned SHA-256 digest
  before it is extracted (`docs/adr/0003-pinning-and-verification.md`).
- Zsh plugins are pinned to full commit SHAs.
- Starting a shell never touches the network.
- Root is only used to install missing base packages and to change the login shell.
