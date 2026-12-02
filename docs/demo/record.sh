#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Runs inside the throwaway VHS container started by scripts/demo.sh: prepares
# a neutral user "demo" with sudo, copies Conque into its home and records the
# tape into /out. The base packages are installed here so that the recording
# shows Conque itself, not the distribution package manager.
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

# Starship shows a "podman" or "docker" badge inside containers: the demo shows
# the prompt of a regular machine. Podman bind-mounts its marker file.
umount /run/.containerenv 2>/dev/null || true
rm -f /run/.containerenv /.dockerenv

cd /out
vhs /src/docs/demo/demo.tape
