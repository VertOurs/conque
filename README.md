<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Conque

[![CI](https://github.com/VertOurs/conque/actions/workflows/ci.yml/badge.svg)](https://github.com/VertOurs/conque/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/VertOurs/conque)](https://github.com/VertOurs/conque/releases)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](LICENSE)

One command for a complete zsh, the same on every Linux distribution: chosen extensions,
a Starship prompt, a Nerd Font for icons, and a clean way back.

- **Same result everywhere**: Debian, Ubuntu, Linux Mint, Fedora, Arch, and NixOS through a
  Home Manager module.
- **Pinned and verified**: every downloaded binary is checked against a SHA-256 digest and
  every zsh plugin is pinned to a commit. No `curl | sh`.
- **Reversible**: your `~/.zshrc` and login shell are saved before anything changes;
  `conque uninstall` puts them back. Bash is never touched.
- **Safe to run again**: a second run updates, it does not break or duplicate anything.
- **Bilingual**: English and French, picked from your locale.

![Conque installs the full pack with --yes, then the new zsh shows its prompt, a suggestion from history, Ctrl+R history search and the Tab menu](docs/demo/demo.gif)

The demo is recorded from [`docs/demo/demo.tape`](docs/demo/demo.tape) with
[VHS](https://github.com/charmbracelet/vhs) in a throwaway container: `scripts/demo.sh`
regenerates it, with the theme pictures below.

## Install

Requirements: one of the distributions above on x86_64 or aarch64, and `sudo` for the
packages Conque may need (zsh, git, curl, fontconfig). Conque asks for the sudo password at the
start, before it changes anything. Without sudo it still works when those packages are already
installed: it then leaves your login shell alone and tells you the `chsh` command to run. Run
it as yourself, not with `sudo`.

```sh
git clone --depth 1 https://github.com/VertOurs/conque.git
./conque/bin/conque install
```

The interactive installer asks
for a pack (or extensions one by one), then shows every theme with its real prompt and
asks for one, shows a summary and waits for your
confirmation before writing anything. Then open a new terminal and set its font to
**JetBrainsMono Nerd Font** if you picked a theme with icons. Conque installs the font but
never changes your terminal settings.

Without questions, for scripts:

```sh
./conque/bin/conque install --yes --pack comfort --theme plain
./conque/bin/conque install --yes --extensions zsh-autosuggestions,fzf-tab --theme jetpack
```

To see what an install would do without changing anything (packages, downloads with their
versions, files written, login shell), add `--dry-run` to any of these commands:

```sh
./conque/bin/conque install --dry-run --pack comfort
```

Running `conque install` again updates to the versions pinned in your copy of Conque. Without
`--pack`, `--extensions` or `--theme`, it keeps the extensions and the theme you already have.

If a step fails (a package mirror or GitHub unreachable, for example), Conque stops and says
which step failed, with its exit code. The full output is in
`~/.local/state/conque/install.log`, with the exact command that failed. Your backup is
never touched by a failed run; `conque uninstall` brings your previous configuration back.

## Packs

| Pack | Adds | What you get |
| --- | --- | --- |
| `essential` | zsh-autosuggestions, zsh-syntax-highlighting, zsh-completions, zsh-history-substring-search | Suggestions from history while typing, commands coloured as you type, hundreds of extra completions, arrow keys search history by what you typed. |
| `comfort` | essential + fzf, fzf-tab, zoxide | Ctrl+R fuzzy history search, Ctrl+T file finder, a fuzzy completion menu, `z part-of-name` to jump to frequent directories. |
| `full` | comfort + eza, bat | `ls`/`ll`/`la` with colours and git status, `cat` with syntax highlighting. |

**zsh-abbr** (abbreviations that expand on space) is in no pack: you can only pick it one by
one, in the menu or with `--extensions`. It is distributed under a **non-commercial license**
(CC BY-NC-SA 4.0 with Hippocratic License terms), so check that it fits your use. Conque
downloads it from its author but does not redistribute it.

## Themes

| Theme | Starship preset | Font | Look |
| --- | --- | --- | --- |
| `tokyo-night` (default) | `tokyo-night` | JetBrainsMono Nerd Font, installed for you | Deep blue and violet powerline blocks, easy on the eyes at night. |
| `gruvbox-rainbow` | `gruvbox-rainbow` | JetBrainsMono Nerd Font, installed for you | A warm retro rainbow in Gruvbox colours, one block per segment. |
| `catppuccin-powerline` | `catppuccin-powerline` | JetBrainsMono Nerd Font, installed for you | Soft Catppuccin pastels in rounded powerline blocks. |
| `pastel-powerline` | `pastel-powerline` | JetBrainsMono Nerd Font, installed for you | A gradient of pastel powerline blocks, from pink to blue. |
| `jetpack` | `jetpack` | JetBrainsMono Nerd Font, installed for you | Light and airy: a short prompt on the left and the details on the right. |
| `minimal` | `nerd-font-symbols` | JetBrainsMono Nerd Font, installed for you | Sober and readable: plain segments with Nerd Font icons. |
| `plain` | `plain-text-symbols` | none, for terminals without a Nerd Font | No icons at all: works in any terminal without a special font. |

Every theme shows the git branch, the duration of the last command and its error code.
The former `icons` and `brackets` themes are still accepted: they become `minimal`, with a
warning, and an existing install moves to `minimal` on the next run.

To see the themes in your own terminal, with your font, without installing anything:

```sh
./conque/bin/conque --preview-themes
```

Squares instead of icons mean that the terminal does not use the JetBrainsMono Nerd Font yet.

Each picture below shows the prompt in a git repository with a modified file, after a
command that failed after 3 seconds:

**tokyo-night**

![The tokyo-night prompt in a git repository after a command that failed after 3 seconds](docs/demo/themes/tokyo-night.png)

**gruvbox-rainbow**

![The gruvbox-rainbow prompt in a git repository after a command that failed after 3 seconds](docs/demo/themes/gruvbox-rainbow.png)

**catppuccin-powerline**

![The catppuccin-powerline prompt in a git repository after a command that failed after 3 seconds](docs/demo/themes/catppuccin-powerline.png)

**pastel-powerline**

![The pastel-powerline prompt in a git repository after a command that failed after 3 seconds](docs/demo/themes/pastel-powerline.png)

**jetpack**

![The jetpack prompt in a git repository after a command that failed after 3 seconds](docs/demo/themes/jetpack.png)

**minimal**

![The minimal prompt in a git repository after a command that failed after 3 seconds](docs/demo/themes/minimal.png)

**plain**

![The plain prompt in a git repository after a command that failed after 3 seconds](docs/demo/themes/plain.png)

## Also included

- History shared between terminals, without duplicates; commands starting with a space are not saved.
- `mkcd <dir>` creates a directory and enters it; `extract <archive>` unpacks tar, zip, 7z, rar, gz, bz2, xz and zst files.
- `maj` updates the whole system with the commands of your distribution, as numbered steps:
  see [Updating the system](#updating-the-system).
- `~/.zshrc.local` is loaded last if it exists. Put your own settings there: Conque never modifies it.
- `~/.zshrc` itself belongs to Conque and is rewritten by every `conque install`. If something
  changed it since (installers of other tools often append a line), Conque keeps a dated
  copy `~/.zshrc.conque-saved.<date>` and tells you to move those lines to `~/.zshrc.local`.
- A `~/.zshrc` that is a symbolic link is replaced by a regular file; the file it pointed to
  is not modified, and `conque uninstall` puts the link back.
- Starting a shell never uses the network.

## Updating the system

`maj` (short for "mise à jour", update in French) runs the update commands of the
distribution it finds in `/etc/os-release`, one numbered step after the other:

| System | Steps |
| --- | --- |
| Debian, Ubuntu, Linux Mint | `sudo apt update`, then `sudo apt full-upgrade` |
| Fedora | `sudo dnf upgrade --refresh` |
| Arch | `sudo pacman -Syu` |
| NixOS with `/etc/nixos/flake.nix` | `nix flake update --flake /etc/nixos`, then `sudo nixos-rebuild switch --flake /etc/nixos` |
| NixOS without a flake | `sudo nixos-rebuild switch --upgrade` |

Then `flatpak update` and `sudo snap refresh` if Flatpak or Snap is installed.

```sh
maj --dry-run   # print the steps, run nothing
maj             # update; the package manager shows the changes and asks before applying them
maj --yes       # update without any question
```

- Your package manager asks for confirmation as usual. On NixOS, where `nixos-rebuild` never
  asks, `maj` asks before it starts.
- `maj` removes nothing on its own: no `autoremove`, no cache cleaning.
- If a step fails, `maj` stops, names the step and returns its exit code.
- On NixOS, set `CONQUE_NIXOS_FLAKE` to the directory of your flake if it is not `/etc/nixos`.
  The NixOS steps are tested with fake commands only, not on a real NixOS yet. Standalone
  Home Manager (`home-manager switch`) is not handled.
- It does not update Conque itself: for that, update your copy of Conque and run
  `conque install` again.

## Uninstall

```sh
conque uninstall        # or ~/.local/share/conque/app/bin/conque uninstall
```

This restores your previous `~/.zshrc` (or removes it if you had none), your previous login
shell, and removes `~/.local/share/conque` and the font. If a step fails, Conque lists what
is already back in place, what is not, with the command for each remaining step, and keeps
the backup and `~/.local/state/conque/uninstall.log` so you can finish by hand. Distribution packages such as zsh
and git are kept, since other programs may use them. Your history file and `~/.zshrc.local`
are kept.

A few caches stay behind, harmless and safe to delete: `~/.cache/zsh/zcompdump` (completion
cache), `~/.local/share/zoxide` (the directories zoxide learned) and the fontconfig cache.

## NixOS and Home Manager

On NixOS, use the flake instead of the installer (which refuses to run there):

```nix
{
  inputs.conque.url = "github:VertOurs/conque";

  outputs = { nixpkgs, home-manager, conque, ... }: {
    homeConfigurations.me = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      modules = [
        conque.homeManagerModules.default
        {
          programs.conque = {
            enable = true;
            pack = "comfort";        # or: extensions = [ "fzf-tab" "zsh-autosuggestions" ];
            theme = "tokyo-night";   # or any theme above
          };
        }
      ];
    };
  };
}
```

The module loads the same zsh configuration and the same plugin commits as the installer;
command line tools come from nixpkgs. To uninstall, set `enable = false`.

Home Manager cannot change your login shell. To make zsh the login shell, add this to your
NixOS configuration (not to Home Manager):

```nix
programs.zsh.enable = true;
users.users.<name>.shell = pkgs.zsh;
```

## Not supported

- Distributions without an adapter (openSUSE, Solus, aerynOS, Alpine...): the installer
  stops before changing anything. Image-based Fedora variants (Silverblue, Kinoite) are
  untested.
- System updates outside `maj`: the installer itself installs missing base packages and
  never upgrades your system. `maj` does not handle image-based systems (`rpm-ostree`).
- macOS and BSD.

## How it works

See [SPEC.md](SPEC.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and the decision
records in [docs/adr](docs/adr). Contributions: [CONTRIBUTING.md](CONTRIBUTING.md).
Security: [SECURITY.md](SECURITY.md).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
