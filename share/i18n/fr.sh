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
	["error.extract"]="échec de l'extraction : %s"
	["error.no_binary"]="aucun téléchargement épinglé pour %s sur cette architecture."
	["error.pin_mismatch"]="%s ne correspond pas à son commit épinglé."
	["error.zsh_check"]="zsh ne démarre pas avec la nouvelle configuration ; le shell de connexion n'a pas été changé."
	["error.unknown_pack"]="pack inconnu : %s (essential, comfort ou full)."
	["error.unknown_theme"]="thème inconnu : %s (voir conque install --help)."
	["error.unknown_extension"]="extension inconnue : %s."
	["error.missing_value"]="l'option %s attend une valeur."
	["error.needs_yes"]="aucun terminal pour poser les questions : utilisez --yes avec --pack ou --extensions et --theme."
	["error.pack_and_extensions"]="utilisez --pack ou --extensions, pas les deux."
	["error.gum_failed"]="gum n'a pas pu démarrer (%s) : les menus sont indisponibles. Relancez la commande, ou utilisez --yes avec --pack et --theme."
	["step.detected"]="Système détecté : %s (gestionnaire de paquets : %s)."
	["step.packages"]="Installation des paquets de base : %s"
	["step.backup"]="Configuration précédente sauvegardée dans %s."
	["step.binaries"]="Installation des outils épinglés (vérifiés par SHA-256)..."
	["step.plugins"]="Installation des extensions zsh aux commits épinglés..."
	["step.font"]="Installation de la police JetBrainsMono Nerd Font..."
	["step.login_shell"]="Shell de connexion réglé sur %s."
	["step.done"]="Terminé. Ouvrez un nouveau terminal pour utiliser zsh."
	["step.font_hint"]="Pour les icônes, choisissez la police « JetBrainsMono Nerd Font » dans votre terminal."
	["step.nothing_to_uninstall"]="Conque n'est pas installé : rien à restaurer."
	["step.uninstalled"]="Conque est supprimé et la configuration précédente restaurée. Ouvrez un nouveau terminal, ou lancez « exec %s -l » pour quitter zsh dans celui-ci."
	["warn.font_fallback"]="la police Nerd Font n'a pas pu être installée (détails dans %s) ; utilisation du thème plain sans icônes."
	["warn.zshrc_edits"]="votre ~/.zshrc a été modifié depuis que Conque l'a écrit (souvent par l'installeur d'un autre outil). Une copie est gardée dans %s : déplacez les lignes utiles dans ~/.zshrc.local, que Conque ne modifie jamais."
	["ui.welcome"]="Conque : un zsh complet, identique sur toutes les distributions."
	["ui.bootstrap_confirm"]="Conque a d'abord besoin de curl, tar et gzip de votre distribution pour afficher ses menus. Installer les paquets de base maintenant ?"
	["ui.cancelled"]="annulé, rien n'a été modifié."
	["ui.mode_header"]="Comment voulez-vous choisir vos extensions ?"
	["ui.mode_pack"]="Prendre un pack tout prêt"
	["ui.mode_custom"]="Choisir les extensions une par une"
	["ui.pack_header"]="Quel pack ?"
	["ui.extensions_header"]="Sélectionnez les extensions (espace pour cocher, entrée pour valider)"
	["ui.theme_header"]="Quel thème de prompt ?"
	["ui.summary_extensions"]="Extensions : %s"
	["ui.summary_theme"]="Thème : %s"
	["ui.summary_changes"]="Conque va sauvegarder ~/.zshrc (première fois seulement), en écrire un nouveau,
installer des outils épinglés dans ~/.local/share/conque et faire de zsh votre shell de connexion.
Votre configuration bash reste intacte."
	["ui.confirm"]="Appliquer ces changements ?"
	["ui.yes"]="Oui"
	["ui.no"]="Non"
	["ui.uninstall_confirm"]="Supprimer Conque et restaurer votre configuration précédente ?"
	["pack.essential"]="Essentiel : suggestions, couleurs de syntaxe, complétions en plus, recherche dans l'historique"
	["pack.comfort"]="Confort : Essentiel plus la recherche floue fzf, le menu de complétion fzf-tab et les sauts zoxide"
	["pack.full"]="Complet : Confort plus eza et bat"
	["ext.zsh-completions"]="Des centaines de complétions supplémentaires pour les outils courants"
	["ext.fzf"]="Recherche floue : Ctrl+R dans l'historique et Ctrl+T pour les fichiers"
	["ext.fzf-tab"]="Remplace le menu de complétion par une recherche fzf (nécessite fzf)"
	["ext.zoxide"]="Aller dans un dossier fréquent avec z <morceau du nom>"
	["ext.eza"]="Un ls moderne avec couleurs et état git (alias ls ll et la)"
	["ext.bat"]="cat avec coloration syntaxique"
	["ext.zsh-autosuggestions"]="Propose la fin de la commande d'après votre historique pendant la frappe"
	["ext.zsh-abbr"]="Abréviations qui se déploient à l'appui sur espace (licence non commerciale)"
	["ext.zsh-syntax-highlighting"]="Colore les commandes pendant la frappe : vert si valide et rouge sinon"
	["ext.zsh-history-substring-search"]="Tapez un morceau de commande puis les flèches pour chercher dans l'historique"
	["phase.preflight"]="détection du système"
	["phase.packages"]="paquets de base"
	["phase.backup"]="sauvegarde de la configuration actuelle"
	["phase.app"]="copie de Conque"
	["phase.binaries"]="téléchargement des outils épinglés"
	["phase.plugins"]="extensions zsh (antidote)"
	["phase.font"]="police Nerd Font"
	["phase.config"]="fichiers de configuration"
	["phase.zsh_check"]="vérification du démarrage de zsh"
	["phase.login_shell"]="changement du shell de connexion"
	["error.install_failed"]="L'installation a échoué à l'étape : %s"
	["error.failed_command"]="Commande : %s"
	["error.exit_code"]="Code de sortie : %s"
	["error.log_file"]="Journal complet : %s"
	["error.backup_safe"]="Votre configuration précédente est intacte dans %s. Pour y revenir : %s"
	["error.nothing_changed"]="Aucun fichier n'a encore été modifié : votre configuration est inchangée."
	["phase.restore_files"]="restauration des fichiers de configuration"
	["phase.restore_shell"]="restauration du shell de connexion"
	["phase.remove_font"]="suppression de la police"
	["phase.remove_files"]="suppression des fichiers de Conque"
	["error.uninstall_failed"]="La désinstallation a échoué à l'étape : %s"
	["restore.done"]="Déjà remis en place :"
	["restore.pending"]="Reste à faire à la main, dans cet ordre :"
	["restore.nothing"]="rien"
	["restore.item_shell"]="shell de connexion %s"
	["restore.item_font"]="suppression de la police"
	["restore.item_files"]="suppression des fichiers de Conque (sauvegarde comprise : en dernier)"
	["restore.backup"]="Sauvegarde : %s (backup.tsv liste chaque fichier et les copies sont dans files/)."
	["error.pacman_install"]="pacman n'a pas pu installer : %s. Votre base de paquets est sans doute périmée : mettez le système à jour avec « sudo pacman -Syu », puis relancez Conque."
	["theme.tokyo-night"]="Des blocs powerline bleu nuit et violet, reposants pour les yeux le soir."
	["theme.gruvbox-rainbow"]="Un arc-en-ciel rétro et chaleureux aux couleurs Gruvbox, un bloc par segment."
	["theme.catppuccin-powerline"]="Les pastels doux de Catppuccin en blocs powerline arrondis."
	["theme.pastel-powerline"]="Un dégradé de blocs powerline pastel, du rose au bleu."
	["theme.jetpack"]="Léger et aéré : une invite courte à gauche et les détails à droite."
	["theme.minimal"]="Sobre et lisible : des segments simples avec des icônes Nerd Font."
	["theme.plain"]="Aucune icône : fonctionne dans tout terminal sans police particulière."
	["warn.theme_renamed"]="le thème « %s » est remplacé par « %s »."
	["ui.gallery_font_hint"]="Aperçu des thèmes. Des carrés à la place des icônes signifient que votre terminal n'utilise pas encore la police JetBrainsMono Nerd Font."
	["ui.keep_theme"]="Garder ce thème ?"
	["ui.review_list"]="Revoir la liste"
	["cli.usage"]="Utilisation : conque <commande> [options]

Commandes :
  install      Installe ou met à jour la configuration zsh
  uninstall    Restaure la configuration précédente
  version      Affiche la version

Options d'install :
  --pack <nom>           essential, comfort ou full
  --extensions <a,b,c>   choisir les extensions une par une au lieu d'un pack
  --theme <nom>          tokyo-night (par défaut), gruvbox-rainbow, catppuccin-powerline,
                         pastel-powerline, jetpack, minimal ou plain
  --preview-themes       affiche l'aperçu des thèmes, puis quitte sans rien installer
  --yes                  ne rien demander, utiliser les options ci-dessus
  -h, --help             affiche cette aide"
)
