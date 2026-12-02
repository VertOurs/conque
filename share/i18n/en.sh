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
	["error.no_binary"]="no pinned download for %s on this architecture."
	["error.pin_mismatch"]="%s does not match its pinned commit."
	["error.zsh_check"]="zsh failed to start with the new configuration; your login shell was not changed."
	["error.unknown_pack"]="unknown pack: %s (essential, comfort or full)."
	["error.unknown_theme"]="unknown theme: %s (icons, brackets or plain)."
	["error.unknown_extension"]="unknown extension: %s."
	["error.missing_value"]="option %s needs a value."
	["error.needs_yes"]="no terminal available for questions: use --yes with --pack or --extensions and --theme."
	["error.pack_and_extensions"]="use either --pack or --extensions, not both."
	["step.detected"]="Detected %s (package manager: %s)."
	["step.packages"]="Installing base packages: %s"
	["step.backup"]="Previous configuration saved in %s."
	["step.binaries"]="Installing pinned tools (verified by SHA-256)..."
	["step.plugins"]="Installing zsh plugins at pinned commits..."
	["step.font"]="Installing JetBrainsMono Nerd Font..."
	["step.login_shell"]="Setting the login shell to %s."
	["step.done"]="Done. Open a new terminal to use zsh. For icons, set your terminal font to \"JetBrainsMono Nerd Font\"."
	["step.nothing_to_uninstall"]="Conque is not installed: nothing to restore."
	["step.uninstalled"]="Conque removed and previous configuration restored. Open a new terminal."
	["warn.font_fallback"]="the Nerd Font could not be installed; using the plain theme without icons."
	["cli.usage"]="Usage: conque <command> [options]

Commands:
  install      Install or update the zsh setup
  uninstall    Restore the previous configuration
  version      Print the version

Options for install:
  --pack <name>          essential, comfort or full
  --extensions <a,b,c>   choose extensions one by one instead of a pack
  --theme <name>         icons, brackets or plain
  --yes                  do not ask anything, use the options above
  -h, --help             show this help"
)
