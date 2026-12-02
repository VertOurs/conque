# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# French catalog. Keys mirror en.sh exactly (checked by tests/unit/i18n.bats).
# shellcheck disable=SC2034 # read by lib/conque/i18n.sh

declare -gA CONQUE_I18N_FR=(
	["log.error"]="erreur :"
	["log.warning"]="attention :"
	["error.no_sudo"]="les droits root sont nécessaires et sudo n'est pas disponible."
	["error.unknown_command"]="commande inconnue : %s (voir conque --help)"
	["error.unknown_option"]="option inconnue : %s (voir conque --help)"
	["cli.usage"]="Utilisation : conque <commande> [options]

Commandes :
  install      Installe ou met à jour la configuration zsh
  uninstall    Restaure la configuration précédente
  version      Affiche la version

Options d'install :
  --pack <nom>           essential, comfort ou full
  --extensions <a,b,c>   choisir les extensions une par une au lieu d'un pack
  --theme <nom>          icons, brackets ou plain
  --yes                  ne rien demander, utiliser les options ci-dessus
  -h, --help             affiche cette aide"
)
