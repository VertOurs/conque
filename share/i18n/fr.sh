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
	["error.nixos"]="NixOS se configure avec le module Home Manager du flake Conque, pas avec cet installeur. Voir le README."
	["error.arch"]="architecture non prise en charge : %s (x86_64 et aarch64 sont prises en charge)."
	["error.unsupported"]="distribution non prise en charge : %s."
	["error.download"]="échec du téléchargement : %s"
	["error.checksum"]="empreinte incorrecte, fichier supprimé : %s"
	["error.no_binary"]="aucun téléchargement épinglé pour %s sur cette architecture."
	["error.pin_mismatch"]="%s ne correspond pas à son commit épinglé."
	["error.zsh_check"]="zsh ne démarre pas avec la nouvelle configuration ; le shell de connexion n'a pas été changé."
	["error.unknown_pack"]="pack inconnu : %s (essential, comfort ou full)."
	["error.unknown_theme"]="thème inconnu : %s (icons, brackets ou plain)."
	["error.unknown_extension"]="extension inconnue : %s."
	["error.missing_value"]="l'option %s attend une valeur."
	["error.needs_yes"]="aucun terminal pour poser les questions : utilisez --yes avec --pack ou --extensions et --theme."
	["error.pack_and_extensions"]="utilisez --pack ou --extensions, pas les deux."
	["step.detected"]="Système détecté : %s (gestionnaire de paquets : %s)."
	["step.packages"]="Installation des paquets de base : %s"
	["step.backup"]="Configuration précédente sauvegardée dans %s."
	["step.binaries"]="Installation des outils épinglés (vérifiés par SHA-256)..."
	["step.plugins"]="Installation des extensions zsh aux commits épinglés..."
	["step.font"]="Installation de la police JetBrainsMono Nerd Font..."
	["step.login_shell"]="Shell de connexion réglé sur %s."
	["step.done"]="Terminé. Ouvrez un nouveau terminal pour utiliser zsh. Pour les icônes, choisissez la police « JetBrainsMono Nerd Font » dans votre terminal."
	["step.nothing_to_uninstall"]="Conque n'est pas installé : rien à restaurer."
	["step.uninstalled"]="Conque est supprimé et la configuration précédente restaurée. Ouvrez un nouveau terminal."
	["warn.font_fallback"]="la police Nerd Font n'a pas pu être installée ; utilisation du thème plain sans icônes."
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
