<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# ADR 0002: Package strategy per distribution

- Status: accepted
- Date: 2026-12-02 (amended 2026-12-02: no system upgrade on Arch)

## Context

Conque promises the same result on Debian, Ubuntu, Linux Mint, Fedora and Arch, and must
accept Solus and aerynOS later without changes to the core. Distribution packages differ in
names and versions (for example eza and bat lag behind or are missing on some releases).

## Decision

- The distribution package manager installs only the base: `zsh`, `git`, `curl`, `tar`,
  `gzip`, `xz`, `fontconfig`, `findutils`, `usermod` and CA certificates. These are stable,
  present everywhere, and security updates come from the distribution.
- Everything that defines the user experience is pinned and identical everywhere:
  Starship, gum, fzf, zoxide, eza and bat are static or glibc release binaries downloaded from
  their official GitHub releases and checked by SHA-256 (see ADR 0003). Zsh plugins and
  antidote are git commits pinned by full SHA.
- Each package manager is an adapter file in `lib/conque/pkg/<name>.sh` that:
  - registers itself with the `os-release` IDs it serves:
    `conque_register_adapter dnf fedora`;
  - defines `conque_pkg_<name>_package <generic>` (generic name to package name) and
    `conque_pkg_<name>_install <packages...>`.
- Detection reads `ID`, then each word of `ID_LIKE`, from `/etc/os-release` and picks the
  first adapter that claims it. Linux Mint (`ID=linuxmint`, `ID_LIKE="ubuntu debian"`) and
  other derivatives are therefore covered by the apt adapter.
- NixOS is detected and refused by the Bash installer: it uses the flake (ADR 0004).
- Packages are only installed when a required command is missing, so a second run needs no
  root access.
- Conque never upgrades the whole system. On Arch, the pacman adapter runs
  `pacman -S --needed --noconfirm` with the current package database, without `-y`:
  refreshing the database without a full upgrade is a partial upgrade, which Arch does not
  support ([System maintenance, Partial upgrades are unsupported][partial]), and upgrading
  the system is the user's decision. When the database is out of date, pacman fails with
  "Target not found" or "Failed retrieving file"; the Arch wiki answer is `pacman -Syu`
  ([Pacman, Packages cannot be retrieved on installation][retrieve]). Conque then stops
  with a message asking the user to run `sudo pacman -Syu` and to run Conque again.
  Earlier versions ran `pacman -Syu`, which upgraded the system without asking.

[partial]: https://wiki.archlinux.org/title/System_maintenance#Partial_upgrades_are_unsupported
[retrieve]: https://wiki.archlinux.org/title/Pacman#Packages_cannot_be_retrieved_on_installation

## Consequences

- Solus (eopkg) or aerynOS (moss) support is one new adapter file plus a container image in
  `scripts/test-distros.sh`.
- Conque owns the update cadence of the user-facing tools; bumping a version means editing
  `share/binaries.tsv` with the new digest.
- Only x86_64 and aarch64 are supported, the architectures for which every upstream publishes
  Linux binaries.
