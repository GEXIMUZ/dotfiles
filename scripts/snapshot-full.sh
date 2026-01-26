#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
EXCLUDES_FILE="$ROOT_DIR/scripts/excludes/home.txt"
PKG_EXCLUDES_FILE="$ROOT_DIR/scripts/excludes/packages.txt"

mkdir -p "$ROOT_DIR/home" "$ROOT_DIR/system/etc"

echo "Syncing home -> repo/home (excluding games + Downloads)..."
if command -v sudo >/dev/null 2>&1; then
    sudo rsync -a --delete --chown="$USER:$USER" --exclude-from="$EXCLUDES_FILE" "$HOME/" "$ROOT_DIR/home/"
else
    rsync -a --delete --exclude-from="$EXCLUDES_FILE" "$HOME/" "$ROOT_DIR/home/"
fi

if command -v pacman >/dev/null 2>&1; then
    echo "Refreshing packages.txt..."
    if [ -f "$PKG_EXCLUDES_FILE" ]; then
        pacman -Qqe | grep -v -F -f "$PKG_EXCLUDES_FILE" > "$ROOT_DIR/packages.txt"
    else
        pacman -Qqe > "$ROOT_DIR/packages.txt"
    fi
fi

if command -v sudo >/dev/null 2>&1; then
    echo "Syncing /etc -> repo/system/etc (sudo)..."
    sudo rsync -a --delete /etc/ "$ROOT_DIR/system/etc/"
fi

echo "Snapshot complete. Review changes, then commit/push."
