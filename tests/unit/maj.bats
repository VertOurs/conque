#!/usr/bin/env bats
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# maj, the system update function, run by a real zsh with fake commands that
# record how they are called.

setup() {
	load ../helpers
	command -v zsh >/dev/null || skip "zsh is not installed"
	ZSH="$(command -v zsh)"
	export LANG=C
	unset LC_ALL LC_MESSAGES NO_COLOR CONQUE_NIXOS_FLAKE
	export CALLS="$BATS_TEST_TMPDIR/calls"
	export CONQUE_REBOOT_FLAG="$BATS_TEST_TMPDIR/reboot-required"
	FAKE_BIN="$BATS_TEST_TMPDIR/fakebin"
	mkdir -p "$FAKE_BIN"
	: >"$CALLS"
	# sudo records itself, then runs the command like the real one.
	printf '#!/bin/sh\necho "sudo" >>"$CALLS"\nexec "$@"\n' >"$FAKE_BIN/sudo"
	chmod +x "$FAKE_BIN/sudo"
	provide apt dnf pacman nix nixos-rebuild
	# Root (the CI container) runs the commands directly: S is what a root
	# command adds to the recorded calls, P what it adds to a printed command.
	if [ "$(id -u)" -eq 0 ]; then
		S="" P=""
	else
		S="sudo|" P="sudo "
	fi
}

# Fake commands: record their name and arguments, exit with FAIL_<name> if set.
provide() {
	local c
	for c in "$@"; do
		cat >"$FAKE_BIN/$c" <<FAKE
#!/bin/sh
echo "$c \$*" >>"\$CALLS"
eval "exit \\\${FAIL_$(echo "$c" | tr - _):-0}"
FAKE
		chmod +x "$FAKE_BIN/$c"
	done
}

# Runs maj in a zsh that only sees the fake commands.
maj() { # os-release fixture, maj arguments...
	local os="$1"
	shift
	CONQUE_OS_RELEASE="$(fixture "os-release/$os")" run "$ZSH" -fc \
		'path=($1); shift; source "$CONQUE_ROOT/share/zsh/maj.zsh"; maj "$@"' zsh "$FAKE_BIN" "$@"
}

calls() { tr '\n' '|' <"$CALLS"; }

@test "Debian: apt update, then apt full-upgrade, through sudo" {
	maj debian </dev/null
	[ "$status" -eq 0 ]
	[ "$(calls)" = "${S}apt update|${S}apt full-upgrade|" ]
	[[ "${lines[0]}" == "maj: Debian GNU/Linux 13 (trixie), 2 step(s)" ]]
	[[ "$output" == *"[1/2] Refresh the package lists"*"\$ ${P}apt update"* ]]
	[[ "$output" == *"[2/2] Upgrade the system packages"* ]]
	[[ "${lines[-1]}" == "maj: done." ]]
}

@test "Ubuntu and Linux Mint use apt, Mint through ID_LIKE" {
	maj ubuntu
	[ "$(calls)" = "${S}apt update|${S}apt full-upgrade|" ]
	: >"$CALLS"
	maj linuxmint
	[ "$(calls)" = "${S}apt update|${S}apt full-upgrade|" ]
}

@test "Fedora: dnf upgrade --refresh" {
	maj fedora
	[ "$status" -eq 0 ]
	[ "$(calls)" = "${S}dnf upgrade --refresh|" ]
}

@test "Arch and EndeavourOS: pacman -Syu" {
	maj arch
	[ "$(calls)" = "${S}pacman -Syu|" ]
	: >"$CALLS"
	maj endeavouros
	[ "$(calls)" = "${S}pacman -Syu|" ]
}

@test "the package manager asks by itself: no assume-yes option without --yes" {
	maj debian
	refute grep -q -- ' -y' "$CALLS"
	maj arch
	refute grep -q -- '--noconfirm' "$CALLS"
}

@test "--yes passes the assume-yes option of each package manager" {
	maj debian --yes
	maj fedora -y
	maj arch --yes
	[ "$(calls)" = "${S}apt update|${S}apt full-upgrade -y|${S}dnf upgrade --refresh -y|${S}pacman -Syu --noconfirm|" ]
}

@test "--dry-run prints the commands and runs nothing" {
	maj fedora --dry-run
	[ "$status" -eq 0 ]
	[[ "$output" == *"maj: dry run, no command is run."* ]]
	[[ "$output" == *"\$ ${P}dnf upgrade --refresh"* ]]
	[[ "$output" != *"maj: done."* ]]
	[ ! -s "$CALLS" ]
}

@test "a failed step stops the update and returns its exit code" {
	FAIL_apt=100 maj debian
	[ "$status" -eq 100 ]
	[ "$(calls)" = "${S}apt update|" ]
	[[ "$output" == *"maj: step 1 failed (exit code 100): ${P}apt update"* ]]
	[[ "$output" != *"maj: done."* ]]
}

@test "flatpak and snap are updated when they are installed" {
	provide flatpak snap
	maj fedora
	[ "$(calls)" = "${S}dnf upgrade --refresh|flatpak update|${S}snap refresh|" ]
	[[ "$output" == *"[2/3] Update the Flatpak applications"*"[3/3] Update the Snap packages"* ]]
	: >"$CALLS"
	maj fedora --yes
	[[ "$(calls)" == *"|flatpak update -y|"* ]]
}

@test "NixOS without a flake: asks, then nixos-rebuild switch --upgrade" {
	export CONQUE_NIXOS_FLAKE="$BATS_TEST_TMPDIR/no-flake"
	maj nixos <<<"y"
	[ "$status" -eq 0 ]
	[ "$(calls)" = "${S}nixos-rebuild switch --upgrade|" ]
}

@test "NixOS: anything but yes cancels, and so does no answer" {
	export CONQUE_NIXOS_FLAKE="$BATS_TEST_TMPDIR/no-flake"
	maj nixos <<<"n"
	[ "$status" -eq 1 ]
	[[ "$output" == *"maj: cancelled, nothing was changed."* ]]
	maj nixos </dev/null
	[ "$status" -eq 1 ]
	[ ! -s "$CALLS" ]
}

@test "NixOS with a flake the user owns: flake update without root, then rebuild" {
	export CONQUE_NIXOS_FLAKE="$BATS_TEST_TMPDIR/flake"
	mkdir -p "$CONQUE_NIXOS_FLAKE"
	touch "$CONQUE_NIXOS_FLAKE/flake.nix"
	maj nixos --yes
	[ "$status" -eq 0 ]
	[ "$(calls)" = "nix flake update --flake $CONQUE_NIXOS_FLAKE|${S}nixos-rebuild switch --flake $CONQUE_NIXOS_FLAKE|" ]
}

@test "NixOS with a flake owned by root: flake update through sudo" {
	[ "$(id -u)" -ne 0 ] || skip "root can write everywhere"
	export CONQUE_NIXOS_FLAKE="$BATS_TEST_TMPDIR/flake"
	mkdir -p "$CONQUE_NIXOS_FLAKE"
	touch "$CONQUE_NIXOS_FLAKE/flake.nix"
	chmod a-w "$CONQUE_NIXOS_FLAKE"
	maj nixos --yes
	chmod u+w "$CONQUE_NIXOS_FLAKE"
	[ "$(calls)" = "${S}nix flake update --flake $CONQUE_NIXOS_FLAKE|${S}nixos-rebuild switch --flake $CONQUE_NIXOS_FLAKE|" ]
}

@test "an unsupported distribution is refused and nothing runs" {
	maj gentoo
	[ "$status" -eq 1 ]
	[[ "$output" == *"maj: unsupported distribution: Gentoo"* ]]
	[ ! -s "$CALLS" ]
}

@test "without sudo and without root, maj says so and runs nothing" {
	[ "$(id -u)" -ne 0 ] || skip "root needs no sudo"
	rm "$FAKE_BIN/sudo"
	maj debian
	[ "$status" -eq 1 ]
	[[ "$output" == *"sudo is not available"* ]]
	[ ! -s "$CALLS" ]
	maj debian --dry-run
	[ "$status" -eq 0 ]
	[[ "$output" == *"\$ ${P}apt update"* ]]
}

@test "an unknown option is refused with the usage hint" {
	maj debian --force
	[ "$status" -eq 2 ]
	[[ "$output" == *"maj: unknown option: --force"* ]]
	[ ! -s "$CALLS" ]
	maj debian --help
	[ "$status" -eq 0 ]
	[[ "$output" == *"Usage: maj [--dry-run] [--yes]"* ]]
}

@test "Debian and Ubuntu: the reboot flag is reported" {
	touch "$CONQUE_REBOOT_FLAG"
	maj debian
	[[ "${lines[-1]}" == "maj: a reboot is needed to finish the update." ]]
}

@test "maj speaks French with a French locale" {
	LANG=fr_FR.UTF-8 maj fedora
	[[ "${lines[0]}" == "maj : Fedora Linux 44 (Workstation Edition), 1 étape(s)" ]]
	[[ "$output" == *"[1/1] Mettre à jour les paquets du système"* ]]
	[[ "${lines[-1]}" == "maj : terminé." ]]
	export CONQUE_NIXOS_FLAKE="$BATS_TEST_TMPDIR/no-flake"
	: >"$CALLS"
	LANG=fr_FR.UTF-8 maj nixos <<<"o"
	[ "$(calls)" = "${S}nixos-rebuild switch --upgrade|" ]
}

@test "no colour codes when the output is not a terminal" {
	maj debian --dry-run
	[[ "$output" != *$'\e['* ]]
}

@test "the shared zsh configuration defines maj" {
	export HOME="$BATS_TEST_TMPDIR/home"
	mkdir -p "$HOME"
	CONQUE_OS_RELEASE="$(fixture os-release/arch)" run "$ZSH" -f -i -c \
		'compinit() { : }; source "$CONQUE_ROOT/share/zsh/zshrc.zsh"; path=($1); maj --dry-run' zsh "$FAKE_BIN" </dev/null
	[[ "$output" == *"\$ ${P}pacman -Syu"* ]]
}
