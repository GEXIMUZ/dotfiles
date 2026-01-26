#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
EXCLUDES_FILE="$ROOT_DIR/scripts/excludes/home.txt"

if [ -d "$ROOT_DIR/home" ]; then
    echo "Restoring repo/home -> $HOME (excluding games + Downloads)..."
    rsync -a --delete --exclude-from="$EXCLUDES_FILE" "$ROOT_DIR/home/" "$HOME/"
fi

if [ -d "$ROOT_DIR/system/etc" ]; then
    echo "Restoring repo/system/etc -> /etc (sudo)..."
    sudo rsync -a --delete "$ROOT_DIR/system/etc/" /etc/
fi

echo "Restore complete."
