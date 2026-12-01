# Conque : brief de la v1 en autonomie

Tu construis seul la v1 de **Conque**, en une passe d'environ 3 heures, dans cette session cloud.
Je ne suis pas là : ne me pose aucune question (l'outil de question est désactivé).
Quand un choix n'est pas tranché ici, prends l'option la plus simple et la plus maintenable,
et note-la dans `docs/internal/RUN-REPORT.md`, section « À valider ».

## 1. Le produit

Conque installe et configure un zsh complet, identique sur toutes les distributions Linux :
extensions choisies, thème, police avec icônes, et retour arrière propre.
Public : utilisateurs Linux qui veulent un bon terminal sans passer une soirée à le configurer.
Le dépôt sera public et sert de vitrine pour un recruteur : maintenabilité et bonnes pratiques au maximum.

### Décisions déjà prises (ne pas rediscuter)

- Langage : Bash. Interface terminal avec gum (charmbracelet).
- Licence : GPL-3.0-or-later. En-têtes SPDX dans chaque fichier source :
  `SPDX-FileCopyrightText: 2026 Conque contributors` et `SPDX-License-Identifier: GPL-3.0-or-later`.
- Gestionnaire d'extensions : antidote. Thème : Starship.
- Conque ne change pas de terminal. Il installe seulement une police Nerd Font (à choisir et vérifier)
  et prévoit un mode sans icônes quand la police manque.
- Distributions v1 : famille apt (Debian, Ubuntu, Linux Mint), Fedora, Arch, NixOS (module Home Manager).
  Solus et aerynOS viendront en v2 : l'architecture doit permettre de les ajouter sans toucher au cœur.
- Packs d'extensions, plus un choix extension par extension avec une phrase d'explication pour chacune :
  - Essentiel : zsh-autosuggestions, zsh-syntax-highlighting, zsh-completions, zsh-history-substring-search.
  - Confort : Essentiel + fzf, fzf-tab, zoxide.
  - Complet : Confort + eza, bat, zsh-abbr.
  Vérifie que chaque projet est maintenu. S'il ne l'est plus, remplace-le et note-le dans « À valider ».
- Interface en anglais et en français dès la première chaîne (langue détectée via LANG, anglais par défaut).
- Code, commits, README et docs techniques en anglais.
  `docs/internal/RUN-REPORT.md` et ton message final : en français, courts, sans tiret cadratin.

### Périmètre v1

- `conque install` : interactif (gum) ou non interactif (`--pack`, `--theme`, `--yes`), avec le même cœur derrière.
- Sauvegarde de la config existante avant toute modification. `conque uninstall` restaure tout,
  y compris le shell par défaut d'origine.
- Relançable sans risque : une deuxième exécution ne casse rien et sert de mise à jour.
- Versions figées : extensions épinglées (tag ou commit), binaires téléchargés (gum, Starship, police si besoin)
  vérifiés par empreinte SHA-256. Jamais de `curl | sh`.
- Choix du thème parmi 3 presets Starship, dont un sans icônes. Noms vérifiés avec la version épinglée.
- Réglages inclus d'office :
  - historique partagé entre onglets, sans doublons, commandes précédées d'une espace non enregistrées ;
  - prompt avec branche git, durée de la dernière commande et code d'erreur ;
  - fichier `~/.zshrc.local` chargé s'il existe, jamais modifié par Conque ;
  - fonctions `extract` (toute archive) et `mkcd` (crée un dossier et y entre) ;
  - aucun accès réseau au démarrage du shell.
- Bash reste intact et utilisable si zsh pose problème.
- NixOS : un flake qui expose un module Home Manager avec les mêmes packs et thèmes.
  Pas d'installeur Bash sous NixOS.

### Hors périmètre v1

À lister dans `ROADMAP.md`, section v2, en liste simple (pas de cases à cocher) :
export et import de profil, aperçu visuel des thèmes, commande `doctor`, notification de fin de commande longue,
« commande introuvable » avec suggestion de paquet, mode SSH léger, réglage automatique de la police du terminal,
démo animée VHS, temps de démarrage mesuré dans le README, Solus, aerynOS.

## 2. Règles de travail

- Vérifie chaque version, nom de paquet, API ou commande sur la source officielle du jour, jamais de mémoire.
  Si c'est impossible, écris `unverified` dans le code ou l'ADR concerné.
- N'exécute jamais l'installeur sur la machine de la session : uniquement dans des conteneurs Docker jetables.
- Ne nomme aucun fichier du dépôt `.zshrc`, `.bashrc` ou `.profile` (chemins protégés) :
  utilise par exemple `share/zshrc.zsh`.
- Aucune donnée personnelle dans le dépôt (noms, machines, adresses, chemins perso). Aucun secret.
- Logique métier séparée de l'interface : le cœur (`lib/`) n'appelle jamais gum, seule la couche UI le fait.
  Un test le garantit.
- Une seule branche de travail (celle de la session), un commit par tâche, Conventional Commits.
  Jamais de push sur main, jamais de force push, jamais de merge : c'est moi qui merge.
- Ouvre une PR en brouillon vers main dès le premier push, et mets-la à jour au fil de l'eau.
- Une tâche = un objectif, aucune amélioration au passage. Un comportement ajouté ou un bug corrigé = un test.
- Avant de dire qu'une tâche est finie : lance `scripts/check.sh` et lis la sortie.
- Dans `ROADMAP.md`, seuls les éléments v1 sont des cases à cocher (`- [ ] `). Coche chaque élément
  dès qu'il est fini, vert et poussé.

## 3. Jalons, dans cet ordre strict

Si le temps manque, arrête-toi à la fin d'un jalon complet et vert, jamais au milieu.

### Jalon 0 : socle

1. Lance `date +%s > .claude/run-started-at` (fichier déjà ignoré par git).
2. Outils de contrôle : shellcheck, shfmt, bats-core (installe-les s'ils manquent).
   `scripts/check.sh` est la source de vérité unique : shellcheck, shfmt en mode diff, tests bats,
   test d'architecture (cœur sans gum), vérification des en-têtes SPDX, couverture avec kcov si disponible
   (seuil fixé dans un ADR). Il reste rapide (moins de 2 minutes).
   Les tests en conteneurs vont dans un script séparé : `scripts/test-distros.sh`.
3. Hook git pre-commit qui lance `scripts/check.sh`, installé par `scripts/setup-dev.sh`.
4. CI GitHub Actions sur chaque PR : `scripts/check.sh`, puis la matrice de conteneurs
   (Debian, Ubuntu, Fedora, Arch) et `nix flake check`.
5. Documents :
   - `CLAUDE.md` : règles de travail, renvoie aux docs sans les recopier ;
   - `SPEC.md` (1 à 2 pages) ;
   - `ROADMAP.md` : bloc « Reprise » en tête, jalons v1 cochables, section v2 ;
   - 3 à 5 ADR dans `docs/adr/` : structure du code et i18n, stratégie de paquets par distribution,
     épinglage et vérification des binaires, module NixOS, seuil de couverture ;
   - README, CHANGELOG, CONTRIBUTING, SECURITY, `docs/ARCHITECTURE.md`, `docs/internal/STATE.md`.

Sortie du jalon : contrôle vert en local et en CI, sur un projet qui ne fait presque rien.

### Jalon 1 : tranche de bout en bout (Fedora)

`conque install --pack essential --yes` dans un conteneur Fedora : installe zsh et git, antidote,
le pack Essentiel et Starship, écrit la config, sauvegarde l'existant.
Puis `conque uninstall` restaure tout.
Test automatisé du cycle complet dans le conteneur, plus un test de la deuxième exécution.

### Jalon 2 : distributions apt et Arch

Adaptateurs apt et pacman, détection via `/etc/os-release` (ID et ID_LIKE).
Linux Mint : image officielle si elle existe (à vérifier), sinon test apt sur Ubuntu
plus un test unitaire de détection avec un `os-release` Mint factice.
Matrice de conteneurs verte pour les trois packs.

### Jalon 3 : interface gum

Menus : choix d'un pack ou des extensions une par une (avec explication), choix du thème,
récapitulatif et confirmation avant d'écrire quoi que ce soit.
gum en version épinglée, identique sur toutes les distributions (justification dans l'ADR).
Textes en français et en anglais. Le mode `--yes` n'a pas besoin de gum.

### Jalon 4 : NixOS

Flake avec un module Home Manager (`homeManagerModules.default`) : packs, thèmes, mêmes réglages zsh.
`nix flake check` vert en CI. Exemple d'utilisation dans le README.

### Jalon 5 : finitions vitrine

README soigné (installation, packs expliqués, désinstallation), CHANGELOG à jour,
nettoyage des restes (fichiers obsolètes, commentaires dans la mauvaise langue), PR prête à relire.

## 4. Fin de session

Écris `docs/internal/RUN-REPORT.md`, en français et court :

- ce qui est fait (jalons cochés) et ce qui ne l'est pas ;
- « À valider » : chaque décision prise seul, en une ligne, avec ta recommandation ;
- checklist de test manuel sur un vrai poste Fedora GNOME : police et icônes, menus gum, thème, désinstallation ;
- UNE action suivante pour moi.

Puis mets à jour le bloc « Reprise », `docs/internal/STATE.md` et le CHANGELOG, pousse,
et termine par un message final avec le lien de la PR et le résumé du RUN-REPORT en 5 lignes maximum.

Le hook Stop (`.claude/hooks/stop-check.sh`) t'empêche de t'arrêter tant que `scripts/check.sh` échoue
ou que des cases v1 restent décochées dans `ROADMAP.md`, dans la limite de 4 heures.
Ne le contourne pas : il fait partie du contrat.
