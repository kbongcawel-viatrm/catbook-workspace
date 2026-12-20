#!/data/data/com.termux/files/usr/bin/bash
# Complete Alpine package setup after an interrupted/incomplete rootfs install.
set -Eeuo pipefail

ROOT="${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"
PROOT="$PREFIX_DIR/bin/proot"

log() { printf '[%s] %s\n' "${0##*/}" "$*"; }
die() { printf '[%s] ERROR: %s\n' "${0##*/}" "$*" >&2; exit 1; }

[[ -d "$ROOT" ]] || die "Alpine rootfs not found: $ROOT"
[[ -x "$ROOT/bin/busybox" ]] || die "Alpine /bin/busybox is missing or not executable. Run scripts/diagnose-proot.sh."
[[ -x "$PROOT" ]] || PROOT="$(command -v proot 2>/dev/null || true)"
[[ -n "$PROOT" && -x "$PROOT" ]] || die "PRoot is missing. Run: pkg install proot"

log "Updating Alpine repositories and installing base packages."
# Clear termux-exec only in the PRoot child; keep this Termux script functional.
LD_PRELOAD= "$PROOT" -0 -r "$ROOT" -w / -b /dev -b /proc /bin/busybox sh -c '
  export HOME=/root
  export PATH=/sbin:/usr/sbin:/bin:/usr/bin
  set -e
  echo "=== Alpine release ==="
  cat /etc/alpine-release
  echo "=== APK repository update ==="
  /sbin/apk update
  echo "=== Install required packages ==="
  /sbin/apk add --no-cache ca-certificates tzdata bash busybox-extras curl wget nano git lynx
  if ! /sbin/apk add --no-cache neofetch; then
    echo "neofetch unavailable; trying fastfetch"
    /sbin/apk add --no-cache fastfetch
  fi
  echo "=== Verify timezone database ==="
  test -e /usr/share/zoneinfo/Asia/Manila
  echo "PASS: /usr/share/zoneinfo/Asia/Manila"
'

install -m 700 "$(dirname "$0")/start-alpine.sh" "$HOME/start-alpine"
log "Alpine package setup completed."
log "Launcher installed at: $HOME/start-alpine"
log "Start Alpine with: ~/start-alpine"
