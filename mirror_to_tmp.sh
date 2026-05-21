#!/usr/bin/env bash
# Mirror this repo to /tmp/beale_repo so MATLAB can resolve script names
# even if the repo lives in an iCloud Drive folder whose path contains `**`.
# Run this once before opening MATLAB if you prefer to manage the mirror
# yourself; run_all.m does the same step automatically.
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
DEST="/tmp/beale_repo"
mkdir -p "$DEST"
rsync -a --delete "$REPO/" "$DEST/"
echo "Mirrored:"
echo "  $REPO"
echo "→ $DEST"
echo ""
echo "In MATLAB:  cd('$DEST'); run_all"
