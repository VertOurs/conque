<!--
SPDX-FileCopyrightText: 2026 Conque contributors
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Conque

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
regenerates it.

## Install

Requirements: one of the distributions above on x86_64 or aarch64, and `sudo` for the
packages Conque may need (zsh, git, curl, fontconfig).

```sh
git clone --depth 1 https://github.com/VertOurs/conque.git
./conque/bin/conque install
```

The interactive installer asks
for a pack (or extensions one by one), a theme, shows a summary and waits for your
confirmation before writing anything. Then open a new terminal and set its font to
**JetBrainsMono Nerd Font** if you picked a theme with icons. Conque installs the font but
never changes your terminal settings.

Without questions, for scripts:

```sh
./conque/bin/conque install --yes --pack comfort --theme plain
./conque/bin/conque install --yes --extensions zsh-autosuggestions,fzf-tab --theme icons
```

Running `conque install` again updates to the versions pinned in your copy of Conque.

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

| Theme | Starship preset | Font |
| --- | --- | --- |
| `icons` (default) | `nerd-font-symbols` | JetBrainsMono Nerd Font, installed for you |
| `brackets` | `bracketed-segments` | JetBrainsMono Nerd Font, installed for you |
| `plain` | `plain-text-symbols` | none, for terminals without a Nerd Font |

Every theme shows the git branch, the duration of the last command and its error code.

## Also included

- History shared between terminals, without duplicates; commands starting with a space are not saved.
- `mkcd <dir>` creates a directory and enters it; `extract <archive>` unpacks tar, zip, 7z, rar, gz, bz2, xz and zst files.
- `~/.zshrc.local` is loaded last if it exists. Put your own settings there: Conque never modifies it.
- Starting a shell never uses the network.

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
            theme = "icons";         # icons, brackets or plain
          };
        }
      ];
    };
  };
}
```

The module loads the same zsh configuration and the same plugin commits as the installer;
command line tools come from nixpkgs. To uninstall, set `enable = false`.

## How it works

See [SPEC.md](SPEC.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and the decision
records in [docs/adr](docs/adr). Contributions: [CONTRIBUTING.md](CONTRIBUTING.md).
Security: [SECURITY.md](SECURITY.md).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
