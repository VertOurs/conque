#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Entry point inside a throwaway container. /src is the read-only repository.

set -Eeuo pipefail

echo "--- smoke test"
/src/bin/conque --version
