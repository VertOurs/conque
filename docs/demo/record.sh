#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Runs inside the throwaway VHS container started by scripts/demo.sh: prepares
# a neutral user "demo" with sudo, copies Conque into its home and records the
# tapes into /out: demo.gif, then one picture per theme in themes/. The base
# packages are installed here so that the recording shows Conque itself, not
# the distribution package manager.
set -Eeuo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends \
	sudo zsh git curl ca-certificates tar gzip xz-utils fontconfig >/dev/null

useradd --create-home --shell /bin/bash demo
printf 'demo ALL=(ALL) NOPASSWD: ALL\n' >/etc/sudoers.d/demo
chmod 0440 /etc/sudoers.d/demo
mkdir -p /home/demo/conque /home/demo/Documents /home/demo/Downloads /home/demo/Projects
cp -R /src/bin /src/lib /src/share /home/demo/conque/
chown -R demo:demo /home/demo

# A git repository with a modified file, for the theme pictures.
su demo -c 'set -e
	mkdir -p ~/Projects/my-project && cd ~/Projects/my-project
	git -c init.defaultBranch=main init -q
	printf "# My project\n" >README.md
	git add README.md
	git -c user.name=demo -c user.email=demo@example.invalid commit -q -m "first commit"
	printf "More to come.\n" >>README.md'

# Starship shows a "podman" or "docker" badge inside containers: the demo shows
# the prompt of a regular machine. Podman bind-mounts its marker file.
umount /run/.containerenv 2>/dev/null || true
rm -f /run/.containerenv /.dockerenv

cd /out
vhs /src/docs/demo/demo.tape
mkdir -p /out/themes
vhs /src/docs/demo/themes.tape
# Only the pictures are kept, not the recording around them.
rm -f /out/themes/recording.gif
