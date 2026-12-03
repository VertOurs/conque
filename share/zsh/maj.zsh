# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# maj ("mise à jour", update in French): full system update with the commands
# of the distribution, as numbered steps (docs/adr/0007). Sourced by zshrc.zsh.
#
# Commands, checked on 2026-12-03:
#   apt      apt update, apt full-upgrade      (apt(8), Debian 13 and Ubuntu 24.04)
#   dnf      dnf upgrade --refresh             (dnf5-upgrade(8), Fedora 44)
#   pacman   pacman -Syu                       (pacman(8), Arch Linux)
#   NixOS    nixos-rebuild switch --upgrade    (NixOS 26.11 manual, "Upgrading NixOS")
#            nix flake update --flake DIR, nixos-rebuild switch --flake DIR
#            (Nix 2.36 manual and wiki.nixos.org/wiki/Nixos-rebuild; unverified
#            on a real NixOS, tested with fake commands only)
#   flatpak  flatpak update                    (flatpak-update(1))
#   snap     snap refresh                      (snap(8))
# The package manager shows what it will do and asks before doing it; maj only
# passes its "assume yes" option with --yes. nixos-rebuild never asks, so maj
# asks itself on NixOS.

maj() {
	emulate -L zsh
	local -A m
	if [[ ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} == fr* ]]; then
		m=(
			usage "Utilisation : maj [--dry-run] [--yes]
Met le système à jour avec les commandes de la distribution.
  -n, --dry-run   affiche les commandes sans les lancer
  -y, --yes       ne demande pas de confirmation
  -h, --help      affiche cette aide"
			option "maj : option inconnue : %s (voir maj --help)"
			unsupported "maj : distribution non prise en charge : %s"
			sudo "maj : les droits root sont nécessaires et sudo est introuvable."
			refresh "Actualiser la liste des paquets"
			upgrade "Mettre à jour les paquets du système"
			nixos "Mettre à jour les canaux et reconstruire le système"
			flake "Mettre à jour les entrées du flake %s"
			rebuild "Reconstruire le système depuis le flake"
			flatpak "Mettre à jour les applications Flatpak"
			snap "Mettre à jour les paquets Snap"
			header "maj : %s, %d étape(s)"
			dry "maj : simulation, aucune commande n'est lancée."
			confirm "Reconstruire le système maintenant ? [o/N] "
			cancelled "maj : annulé, rien n'a été modifié."
			failed "maj : l'étape %d a échoué (code %d) : %s"
			done "maj : terminé."
			reboot "maj : un redémarrage est nécessaire pour finir la mise à jour."
		)
	else
		m=(
			usage "Usage: maj [--dry-run] [--yes]
Updates the system with the commands of the distribution.
  -n, --dry-run   print the commands without running them
  -y, --yes       do not ask for confirmation
  -h, --help      show this help"
			option "maj: unknown option: %s (see maj --help)"
			unsupported "maj: unsupported distribution: %s"
			sudo "maj: root privileges are required and sudo is not available."
			refresh "Refresh the package lists"
			upgrade "Upgrade the system packages"
			nixos "Update the channels and rebuild the system"
			flake "Update the inputs of the flake %s"
			rebuild "Rebuild the system from the flake"
			flatpak "Update the Flatpak applications"
			snap "Update the Snap packages"
			header "maj: %s, %d step(s)"
			dry "maj: dry run, no command is run."
			confirm "Rebuild the system now? [y/N] "
			cancelled "maj: cancelled, nothing was changed."
			failed "maj: step %d failed (exit code %d): %s"
			done "maj: done."
			reboot "maj: a reboot is needed to finish the update."
		)
	fi

	local dry=0 yes=0 arg
	for arg in "$@"; do
		case $arg in
			-n|--dry-run) dry=1 ;;
			-y|--yes) yes=1 ;;
			-h|--help) print -r -- $m[usage]; return 0 ;;
			*) printf "$m[option]\n" $arg >&2; return 2 ;;
		esac
	done

	# Distribution family: ID first, then each ID_LIKE entry, as the installer does.
	local file=${CONQUE_OS_RELEASE:-/etc/os-release} line id= like= name= family= word
	if [[ -r $file ]]; then
		while IFS= read -r line; do
			case $line in
				ID=*) id=${(Q)line#ID=} ;;
				ID_LIKE=*) like=${(Q)line#ID_LIKE=} ;;
				PRETTY_NAME=*) name=${(Q)line#PRETTY_NAME=} ;;
			esac
		done <$file
	fi
	for word in $id ${=like}; do
		case $word in
			debian|ubuntu) family=apt ;;
			fedora) family=dnf ;;
			arch) family=pacman ;;
			nixos) family=nixos ;;
		esac
		[[ -n $family ]] && break
	done
	if [[ -z $family ]]; then
		printf "$m[unsupported]\n" ${name:-${id:-?}} >&2
		return 1
	fi

	local sudo=
	if (( EUID != 0 )); then
		# A dry run only prints: it does not need sudo to be there.
		if (( ! dry && ! $+commands[sudo] )); then
			print -ru2 -- $m[sudo]
			return 1
		fi
		sudo="sudo "
	fi

	# One title and one command per step; a command is a list of plain words.
	# With --yes, the "assume yes" option of each package manager is added.
	local -a titles=() steps=()
	local ask=0 flake=${CONQUE_NIXOS_FLAKE:-/etc/nixos} assume=
	case $family in
		apt)
			(( yes )) && assume=" -y"
			titles+=($m[refresh]) steps+=("${sudo}apt update")
			titles+=($m[upgrade]) steps+=("${sudo}apt full-upgrade$assume")
			;;
		dnf)
			(( yes )) && assume=" -y"
			titles+=($m[upgrade]) steps+=("${sudo}dnf upgrade --refresh$assume")
			;;
		pacman)
			(( yes )) && assume=" --noconfirm"
			titles+=($m[upgrade]) steps+=("${sudo}pacman -Syu$assume")
			;;
		nixos)
			ask=1
			if [[ -e $flake/flake.nix ]]; then
				titles+=("$(printf $m[flake] $flake)")
				# A flake the user can write (a personal repository) is updated
				# without root, so that its files keep their owner.
				if [[ -w $flake ]]; then
					steps+=("nix flake update --flake $flake")
				else
					steps+=("${sudo}nix flake update --flake $flake")
				fi
				titles+=($m[rebuild]) steps+=("${sudo}nixos-rebuild switch --flake $flake")
			else
				titles+=($m[nixos]) steps+=("${sudo}nixos-rebuild switch --upgrade")
			fi
			;;
	esac
	if (( $+commands[flatpak] )); then
		assume=
		(( yes )) && assume=" -y"
		titles+=($m[flatpak]) steps+=("flatpak update$assume")
	fi
	if (( $+commands[snap] )); then
		titles+=($m[snap]) steps+=("${sudo}snap refresh")
	fi

	# Colours on a terminal only, and never with NO_COLOR (https://no-color.org).
	local bold= dim= reset=
	if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
		bold=$'\e[1;36m' dim=$'\e[2m' reset=$'\e[0m'
	fi

	local -i i n=${#steps} rc
	local step
	printf "$m[header]\n" "${name:-$id}" $n
	(( dry )) && print -r -- $m[dry]
	if (( ask && ! dry && ! yes )); then
		local answer
		read -r "answer?$m[confirm]" || answer=
		if [[ $answer != [yYoO]* ]]; then
			print -r -- $m[cancelled]
			return 1
		fi
	fi
	for (( i = 1; i <= n; i++ )); do
		step=${steps[i]}
		print -r -- "${bold}[$i/$n] ${titles[i]}${reset}"
		print -r -- "${dim}      \$ $step${reset}"
		(( dry )) && continue
		${=step}
		rc=$?
		if (( rc )); then
			printf "$m[failed]\n" $i $rc $step >&2
			return $rc
		fi
	done
	(( dry )) && return 0
	print -r -- $m[done]
	# Debian and Ubuntu leave this file when a new kernel or library needs a reboot.
	[[ -e ${CONQUE_REBOOT_FLAG:-/var/run/reboot-required} ]] && print -r -- $m[reboot]
	return 0
}
