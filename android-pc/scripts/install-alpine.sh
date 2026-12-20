#!/data/data/com.termux/files/usr/bin/bash
# Alpine userspace installer for 32-bit or 64-bit Termux + PRoot; no Android system writes.
set -Eeuo pipefail
NAME="${0##*/}"
VERSION="${ALPINE_VERSION:-3.25.1}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"
ALPINE_DIR="${ALPINE_DIR:-$HOME/alpine}"
WORK="${WORK_DIR:-$HOME/.cache/alpine-installer}"
START="$HOME/start-alpine"
GUI=0 DRY=0 FORCE=0

log(){ printf '[%s] %s\n' "$NAME" "$*"; }
die(){ printf '[%s] ERROR: %s\n' "$NAME" "$*" >&2; exit 1; }

usage(){
  cat <<EOF
Usage: $NAME [--gui] [--dry-run] [--force] [--help]
  --gui       Install optional NetSurf/Openbox/Xterm/fonts (Termux:X11 needed separately)
  --dry-run   Detect Termux ARM architecture and show planned operations; make no changes
  --force     DELETE and replace the default $HOME/alpine directory
  --help      Show help
Default packages include neofetch (fastfetch fallback) and lynx text browser.
EOF
}
while (($#)); do
  case "$1" in
    --gui) GUI=1 ;;
    --dry-run) DRY=1 ;;
    --force) FORCE=1 ;;
    --help|-h) usage; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
  shift
done

ARCH=
HOST_ARCH="$(dpkg --print-architecture 2>/dev/null || true)"
KERNEL_ARCH="$(uname -m)"
case "$HOST_ARCH:$KERNEL_ARCH" in
  aarch64:aarch64|aarch64:arm64) ARCH=aarch64 ;;
  arm:armv7l|arm:armv8l|arm:arm) ARCH=armv7 ;;
  *) die "Unsupported Termux/kernel architecture: package=$HOST_ARCH kernel=$KERNEL_ARCH (supported: armv7 32-bit or aarch64 64-bit)." ;;
esac
BASE="https://dl-cdn.alpinelinux.org/alpine/v3.25/releases/$ARCH"
ROOTFS="alpine-minirootfs-$VERSION-$ARCH.tar.gz"
URL="$BASE/$ROOTFS"

[[ -n "${PREFIX:-}" && -d "$PREFIX_DIR" ]] || die "Run inside Termux; PREFIX is not set."
[[ -x "$PREFIX_DIR/bin/pkg" ]] || die "Termux pkg command not found."
command -v pkg >/dev/null 2>&1 || die "Termux pkg command is unavailable."

if [[ "$DRY" == 1 ]]; then
  log "Termux architecture checks passed: package=$HOST_ARCH kernel=$KERNEL_ARCH Alpine=$ARCH."
  log "The installer will install curl, tar, coreutils and proot."
  log "Would fetch $URL, verify SHA-256, and extract to $ALPINE_DIR."
  log "Would install Alpine: ca-certificates tzdata bash busybox-extras curl wget nano git lynx neofetch (fastfetch fallback)."
  [[ "$GUI" == 1 ]] && log "Would add NetSurf/Openbox/Xterm/DBus/fonts."
  exit 0
fi

if [[ -e "$ALPINE_DIR" ]]; then
  if [[ "$GUI" == 1 && "$FORCE" == 0 && -x "$ALPINE_DIR/bin/sh" ]]; then
    pkg update -y
    pkg install -y proot curl tar coreutils
    # Disable termux-exec only in the PRoot child; preserve the parent Termux shell.
    LD_PRELOAD= "$PREFIX_DIR/bin/proot" -0 -r "$ALPINE_DIR" -w /root -b /dev -b /proc /bin/sh -c \
      'export PATH=/sbin:/usr/sbin:/bin:/usr/bin; apk update && apk add --no-cache netsurf openbox xterm dbus fontconfig ttf-dejavu'
    log "GUI packages installed; configure Termux:X11 separately (see README)."
    exit 0
  fi
  [[ "$FORCE" == 1 && "$ALPINE_DIR" == "$HOME/alpine" ]] || die "$ALPINE_DIR exists and was preserved. Use --gui to add GUI packages or back it up before --force."
  log "Removing $ALPINE_DIR because --force was explicitly requested."
  rm -rf -- "$ALPINE_DIR"
fi

mkdir -p "$WORK"
pkg update -y
pkg install -y proot curl tar coreutils
for c in curl tar sha256sum proot; do command -v "$c" >/dev/null 2>&1 || die "Required host command missing after pkg install: $c"; done
ARCHIVE="$WORK/$ROOTFS.part"
CHECKSUM="$WORK/$ROOTFS.sha256"
STAGING="$WORK/rootfs-staging"
cleanup(){ rm -f -- "$ARCHIVE" "$CHECKSUM"; rm -rf -- "$STAGING"; }
trap cleanup EXIT
curl --fail --location --retry 3 --connect-timeout 20 -o "$ARCHIVE" "$URL"
curl --fail --location --retry 3 --connect-timeout 20 -o "$CHECKSUM" "$URL.sha256"
EXPECTED="$(awk 'NR==1 {print $1}' "$CHECKSUM")"
[[ "$EXPECTED" =~ ^[[:xdigit:]]{64}$ ]] || die "Invalid SHA-256 file."
ACTUAL="$(sha256sum "$ARCHIVE" | awk '{print $1}')"
[[ "${ACTUAL,,}" == "${EXPECTED,,}" ]] || die "Alpine archive SHA-256 mismatch."
log "Archive checksum verified."

mkdir -p "$STAGING"
tar -xzf "$ARCHIVE" -C "$STAGING"
[[ -x "$STAGING/bin/sh" || -x "$STAGING/bin/busybox" ]] || die "Rootfs extraction did not produce a shell."
mv "$STAGING" "$ALPINE_DIR"
if [[ -s "$PREFIX_DIR/etc/resolv.conf" ]]; then cp "$PREFIX_DIR/etc/resolv.conf" "$ALPINE_DIR/etc/resolv.conf"; fi
mkdir -p "$ALPINE_DIR/etc/apk" "$ALPINE_DIR/etc/profile.d"
cat > "$ALPINE_DIR/etc/apk/repositories" <<'REPOS'
https://dl-cdn.alpinelinux.org/alpine/v3.25/main
https://dl-cdn.alpinelinux.org/alpine/v3.25/community
REPOS
printf '%s\n' 'export LANG=C.UTF-8' 'export EDITOR=nano' > "$ALPINE_DIR/etc/profile.d/termux.sh"

run_alpine(){
  # Disable termux-exec only in the PRoot child; preserve this installer process.
  LD_PRELOAD= "$PREFIX_DIR/bin/proot" -0 -r "$ALPINE_DIR" -w /root -b /dev -b /proc \
    /bin/sh -c 'export HOME=/root TERM="$1" PATH=/sbin:/usr/sbin:/bin:/usr/bin; exec /bin/sh -c "$2"' \
    sh "${TERM:-xterm-256color}" "$1"
}
run_alpine 'apk update && apk upgrade && apk add --no-cache ca-certificates tzdata bash busybox-extras curl wget nano git lynx neofetch || apk add --no-cache ca-certificates tzdata bash busybox-extras curl wget nano git lynx fastfetch'
if [[ "$GUI" == 1 ]]; then
  run_alpine 'apk add --no-cache netsurf openbox xterm dbus fontconfig ttf-dejavu'
fi

cat > "$START" <<'LAUNCH'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
ROOT="${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"
PROOT="$PREFIX_DIR/bin/proot"
[[ -x "$PROOT" ]] || { echo 'Missing proot: pkg install proot' >&2; exit 1; }
[[ -x "$ROOT/bin/busybox" ]] || { echo "Alpine rootfs or BusyBox not found: $ROOT" >&2; exit 1; }
BIND=(-b /dev -b /proc)
if [[ -d "$HOME/storage/shared" ]]; then
  mkdir -p "$ROOT/mnt/shared"
  BIND+=(-b "$HOME/storage/shared:/mnt/shared")
fi
if [[ -n "${TMPDIR:-}" && -d "$TMPDIR/.X11-unix" ]]; then
  mkdir -p "$ROOT/tmp/.X11-unix"
  BIND+=(-b "$TMPDIR/.X11-unix:/tmp/.X11-unix")
fi
LD_PRELOAD= "$PROOT" -0 -r "$ROOT" -w /root "${BIND[@]}" \
  /bin/sh -c 'export HOME=/root TERM="$1" DISPLAY="$2" PATH=/sbin:/usr/sbin:/bin:/usr/bin; exec /bin/bash -l' \
  sh "${TERM:-xterm-256color}" "${DISPLAY:-:0}"
LAUNCH
chmod 700 "$START"
log "Installed Alpine $VERSION ($ARCH). Launch with: $START"
log "Optional shared storage: run termux-setup-storage, then access it at /mnt/shared."
if [[ "$GUI" == 1 ]]; then log "GUI packages are installed; a running Termux:X11 server is still required."; fi
