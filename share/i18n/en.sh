# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# English catalog: the reference. Every key must also exist in fr.sh.
# shellcheck disable=SC2034 # read by lib/conque/i18n.sh

declare -gA CONQUE_I18N_EN=(
	["log.error"]="error:"
	["log.warning"]="warning:"
	["error.no_sudo"]="root privileges are required and sudo is not available."
	["error.unknown_command"]="unknown command: %s (see conque --help)"
	["error.unknown_option"]="unknown option: %s (see conque --help)"
	["error.nixos"]="NixOS is managed with the Home Manager module from the Conque flake, not with this installer. See the README."
	["error.arch"]="unsupported architecture: %s (x86_64 and aarch64 are supported)."
	["error.unsupported"]="unsupported distribution: %s."
	["error.download"]="download failed: %s"
	["error.checksum"]="checksum mismatch, file deleted: %s"
	["error.extract"]="extraction failed: %s"
	["error.no_binary"]="no pinned download for %s on this architecture."
	["error.pin_mismatch"]="%s does not match its pinned commit."
	["error.zsh_check"]="zsh failed to start with the new configuration; your login shell was not changed."
	["error.unknown_pack"]="unknown pack: %s (essential, comfort or full)."
	["error.unknown_theme"]="unknown theme: %s (see conque install --help)."
	["error.unknown_extension"]="unknown extension: %s."
	["error.missing_value"]="option %s needs a value."
	["error.needs_yes"]="no terminal available for questions: use --yes with --pack or --extensions and --theme."
	["error.pack_and_extensions"]="use either --pack or --extensions, not both."
	["error.gum_failed"]="gum could not run (%s): the menus are unavailable. Run the command again, or use --yes with --pack and --theme."
	["step.detected"]="Detected %s (package manager: %s)."
	["step.packages"]="Installing base packages: %s"
	["step.backup"]="Previous configuration saved in %s."
	["step.binaries"]="Installing pinned tools (verified by SHA-256)..."
	["step.plugins"]="Installing zsh plugins at pinned commits..."
	["step.font"]="Installing JetBrainsMono Nerd Font..."
	["step.login_shell"]="Setting the login shell to %s."
	["step.done"]="Done. Open a new terminal to use zsh."
	["step.font_hint"]="For icons, set your terminal font to \"JetBrainsMono Nerd Font\"."
	["step.nothing_to_uninstall"]="Conque is not installed: nothing to restore."
	["step.uninstalled"]="Conque removed and previous configuration restored. Open a new terminal, or run \"exec %s -l\" to leave zsh in this one."
	["warn.font_fallback"]="the Nerd Font could not be installed (details in %s); using the plain theme without icons."
	["warn.zshrc_edits"]="your ~/.zshrc was changed since Conque wrote it (often by the installer of another tool). A copy is kept in %s: move the lines you need to ~/.zshrc.local, which Conque never modifies."
	["ui.welcome"]="Conque: a complete zsh, the same on every distribution."
	["ui.bootstrap_confirm"]="Conque first needs curl, tar and gzip from your distribution to show its menus. Install the base packages now?"
	["ui.cancelled"]="cancelled, nothing was changed."
	["ui.mode_header"]="How do you want to choose your extensions?"
	["ui.mode_pack"]="Pick a ready-made pack"
	["ui.mode_custom"]="Choose extensions one by one"
	["ui.pack_header"]="Which pack?"
	["ui.extensions_header"]="Select extensions (space to toggle, enter to confirm)"
	["ui.theme_header"]="Which prompt theme?"
	["ui.summary_extensions"]="Extensions: %s"
	["ui.summary_theme"]="Theme: %s"
	["ui.summary_changes"]="Conque will back up ~/.zshrc (first run only), write a new one,
install pinned tools in ~/.local/share/conque and make zsh your login shell.
Your bash configuration stays untouched."
	["ui.confirm"]="Apply these changes?"
	["ui.yes"]="Yes"
	["ui.no"]="No"
	["ui.uninstall_confirm"]="Remove Conque and restore your previous configuration?"
	["pack.essential"]="Essential: suggestions, syntax colours, extra completions, history search"
	["pack.comfort"]="Comfort: Essential plus fzf fuzzy finding, fzf-tab completion menu and zoxide jumps"
	["pack.full"]="Full: Comfort plus eza and bat"
	["ext.zsh-completions"]="Hundreds of extra completion definitions for common tools"
	["ext.fzf"]="Fuzzy finder: Ctrl+R searches history and Ctrl+T finds files"
	["ext.fzf-tab"]="Replaces the completion menu with an fzf search (needs fzf)"
	["ext.zoxide"]="Jump to frequent directories with z <part of the name>"
	["ext.eza"]="Modern ls with colours and git status (aliases ls ll and la)"
	["ext.bat"]="cat with syntax highlighting"
	["ext.zsh-autosuggestions"]="Suggests the rest of a command from your history as you type"
	["ext.zsh-abbr"]="Abbreviations that expand when you press space (non-commercial license)"
	["ext.zsh-syntax-highlighting"]="Colours commands as you type: green if valid and red if not"
	["ext.zsh-history-substring-search"]="Type part of a command then use the arrow keys to search history"
	["phase.preflight"]="system detection"
	["phase.packages"]="base packages"
	["phase.backup"]="backup of the current configuration"
	["phase.app"]="copy of Conque"
	["phase.binaries"]="download of the pinned tools"
	["phase.plugins"]="zsh plugins (antidote)"
	["phase.font"]="Nerd Font"
	["phase.config"]="configuration files"
	["phase.zsh_check"]="zsh start check"
	["phase.login_shell"]="login shell change"
	["error.install_failed"]="Installation failed at step: %s"
	["error.failed_command"]="Command: %s"
	["error.exit_code"]="Exit code: %s"
	["error.log_file"]="Full log: %s"
	["error.backup_safe"]="Your previous configuration is intact in %s. To go back to it: %s"
	["error.nothing_changed"]="No file was modified yet: your configuration is unchanged."
	["phase.restore_files"]="restore of the configuration files"
	["phase.restore_shell"]="restore of the login shell"
	["phase.remove_font"]="removal of the font"
	["phase.remove_files"]="removal of the Conque files"
	["error.uninstall_failed"]="Uninstall failed at step: %s"
	["restore.done"]="Already back in place:"
	["restore.pending"]="Still to do by hand, in this order:"
	["restore.nothing"]="nothing"
	["restore.item_shell"]="login shell %s"
	["restore.item_font"]="font removal"
	["restore.item_files"]="removal of the Conque files (backup included: do it last)"
	["restore.backup"]="Backup: %s (backup.tsv lists each file and the copies are in files/)."
	["error.pacman_install"]="pacman could not install: %s. Your package database is probably out of date: update the system with \"sudo pacman -Syu\", then run Conque again."
	["theme.tokyo-night"]="Deep blue and violet powerline blocks, easy on the eyes at night."
	["theme.gruvbox-rainbow"]="A warm retro rainbow in Gruvbox colours, one block per segment."
	["theme.catppuccin-powerline"]="Soft Catppuccin pastels in rounded powerline blocks."
	["theme.pastel-powerline"]="A gradient of pastel powerline blocks, from pink to blue."
	["theme.jetpack"]="Light and airy: a short prompt on the left and the details on the right."
	["theme.minimal"]="Sober and readable: plain segments with Nerd Font icons."
	["theme.plain"]="No icons at all: works in any terminal without a special font."
	["warn.theme_renamed"]="the \"%s\" theme is replaced by \"%s\"."
	["ui.gallery_font_hint"]="Theme previews. Squares instead of icons mean that your terminal does not use the JetBrainsMono Nerd Font yet."
	["ui.keep_theme"]="Keep this theme?"
	["ui.review_list"]="Review the list"
	["cli.usage"]="Usage: conque <command> [options]

Commands:
  install      Install or update the zsh setup
  uninstall    Restore the previous configuration
  version      Print the version

Options for install:
  --pack <name>          essential, comfort or full
  --extensions <a,b,c>   choose extensions one by one instead of a pack
  --theme <name>         tokyo-night (default), gruvbox-rainbow, catppuccin-powerline,
                         pastel-powerline, jetpack, minimal or plain
  --preview-themes       show the theme previews, then quit without installing anything
  --yes                  do not ask anything, use the options above
  -h, --help             show this help"
)
