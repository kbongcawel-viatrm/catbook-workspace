#!/data/data/com.termux/files/usr/bin/bash
# Launch the existing Alpine PRoot userspace from Termux.
set -Eeuo pipefail

ROOT="${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"
PROOT="$PREFIX_DIR/bin/proot"

if [[ ! -x "$PROOT" ]]; then
  PROOT="$(command -v proot 2>/dev/null || true)"
fi
[[ -n "$PROOT" && -x "$PROOT" ]] || {
  echo "ERROR: PRoot is missing. Run: pkg install proot" >&2
  exit 1
}
[[ -x "$ROOT/bin/busybox" ]] || {
  echo "ERROR: Alpine BusyBox is missing or not executable: $ROOT/bin/busybox" >&2
  echo "Run: bash scripts/diagnose-proot.sh" >&2
  exit 1
}

# Keep the parent Termux shell's preload; disable it only for the PRoot child.
BIND=(-b /dev -b /proc)
if [[ -d "$HOME/storage/shared" ]]; then
  mkdir -p "$ROOT/mnt/shared"
  BIND+=(-b "$HOME/storage/shared:/mnt/shared")
fi
if [[ -n "${TMPDIR:-}" && -d "$TMPDIR/.X11-unix" ]]; then
  mkdir -p "$ROOT/tmp/.X11-unix"
  BIND+=(-b "$TMPDIR/.X11-unix:/tmp/.X11-unix")
fi

LD_PRELOAD= "$PROOT" -0 -r "$ROOT" -w / "${BIND[@]}" \
  /bin/busybox sh -c '
    export HOME=/root
    export TERM="$1"
    export DISPLAY="$2"
    export PATH=/sbin:/usr/sbin:/bin:/usr/bin
    exec /bin/busybox sh -l
  ' sh "${TERM:-xterm-256color}" "${DISPLAY:-:0}"
