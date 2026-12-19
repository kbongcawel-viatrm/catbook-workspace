#!/usr/bin/env bash
set -Eeuo pipefail

SRC="${ALPINE_ROOTFS:-$HOME/alpine-tv/rootfs}"
BACKUP_DIR="${ALPINE_BACKUP_DIR:-$HOME/alpine-tv/backups}"
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
HOST=$(hostname 2>/dev/null || echo device)
OUT="$BACKUP_DIR/alpine-tv-${HOST}-$STAMP.tar.gz"

[[ -d "$SRC" ]] || { echo "ERROR: rootfs not found: $SRC" >&2; exit 2; }
command -v tar >/dev/null 2>&1 || { echo "ERROR: tar is required." >&2; exit 127; }
command -v sha256sum >/dev/null 2>&1 || { echo "ERROR: sha256sum is required." >&2; exit 127; }

mkdir -p "$BACKUP_DIR"
umask 077
tar --numeric-owner -czf "$OUT" -C "$(dirname "$SRC")" "$(basename "$SRC")"
sha256sum "$OUT" > "$OUT.sha256"
tar -tzf "$OUT" >/dev/null

echo "Backup created: $OUT"
echo "Checksum: $OUT.sha256"
echo "Copy both files off-device. This archive may contain personal data; protect it."
