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
