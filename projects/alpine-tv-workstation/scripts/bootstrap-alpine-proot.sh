#!/usr/bin/env bash
set -Eeuo pipefail

# Run inside an Android terminal runtime with proot, tar, sha256sum and curl/wget.
# Only creates a dedicated userspace directory; never flashes or partitions.
APPLY=0
DEST="${ALPINE_ROOTFS:-$HOME/alpine-tv/rootfs}"
ARCHIVE_URL="${ALPINE_MINIROOTFS_URL:-}"
EXPECTED_SHA256="${ALPINE_MINIROOTFS_SHA256:-}"
WORKDIR="${ALPINE_WORKDIR:-$HOME/alpine-tv/downloads}"

usage() {
  cat <<'EOF'
Usage: bootstrap-alpine-proot.sh --apply

Required environment:
  ALPINE_MINIROOTFS_URL      Exact official Alpine AArch64 minirootfs URL
  ALPINE_MINIROOTFS_SHA256   Expected SHA256 from Alpine published checksum

Optional:
  ALPINE_ROOTFS              Destination (default ~/alpine-tv/rootfs)
  ALPINE_WORKDIR             Download directory (default ~/alpine-tv/downloads)

The release URL and checksum must be obtained from Alpine's official downloads page.
EOF
}

while (($#)); do
  case "$1" in
    --apply) APPLY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

if (( APPLY == 0 )); then
  echo "DRY RUN: no files changed."
  usage
  exit 0
fi

for bin in proot tar sha256sum awk; do
  command -v "$bin" >/dev/null 2>&1 || { echo "ERROR: missing command: $bin" >&2; exit 127; }
done
if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
  echo "ERROR: install curl or wget first." >&2
  exit 127
fi

[[ -n "$ARCHIVE_URL" && -n "$EXPECTED_SHA256" ]] || {
  echo "ERROR: ALPINE_MINIROOTFS_URL and ALPINE_MINIROOTFS_SHA256 are required." >&2
  exit 2
}
[[ "$EXPECTED_SHA256" =~ ^[a-fA-F0-9]{64}$ ]] || { echo "ERROR: invalid SHA256." >&2; exit 2; }
[[ "$ARCHIVE_URL" == https://dl-cdn.alpinelinux.org/alpine/*/releases/aarch64/alpine-minirootfs-*.tar.gz ]] || {
  echo "ERROR: require official AArch64 minirootfs URL on dl-cdn.alpinelinux.org." >&2
  exit 2
}

[[ "$DEST" != "/" && "$DEST" != "$HOME" ]] || { echo "ERROR: unsafe destination: $DEST" >&2; exit 2; }
[[ ! -e "$DEST" ]] || { echo "ERROR: destination exists; refusing overwrite: $DEST" >&2; exit 3; }

parent=$(dirname "$DEST")
base=$(basename "$DEST")
mkdir -p "$parent" "$WORKDIR"
tmp="$parent/.$base.tmp.$$"
[[ ! -e "$tmp" ]] || { echo "ERROR: staging path already exists: $tmp" >&2; exit 3; }
cleanup() { [[ -n "${tmp:-}" && -d "$tmp" ]] && rm -rf -- "$tmp"; }
trap cleanup EXIT

archive="$WORKDIR/${ARCHIVE_URL##*/}"
if [[ ! -f "$archive" ]]; then
  if command -v curl >/dev/null 2>&1; then
    curl --fail --location --proto '=https' --tlsv1.2 "$ARCHIVE_URL" -o "$archive"
  else
    wget -O "$archive" "$ARCHIVE_URL"
  fi
fi

actual=$(sha256sum "$archive" | awk '{print $1}')
[[ "${actual,,}" == "${EXPECTED_SHA256,,}" ]] || {
  echo "ERROR: SHA256 mismatch. Expected $EXPECTED_SHA256, got $actual" >&2
  exit 4
}

mkdir -p "$tmp"
tar -xzf "$archive" -C "$tmp"
[[ -x "$tmp/bin/busybox" || -x "$tmp/bin/sh" ]] || {
  echo "ERROR: archive does not look like an Alpine rootfs." >&2
  exit 5
}
mv -- "$tmp" "$DEST"
tmp=""

echo "Alpine rootfs extracted to: $DEST"
echo "Next: launch using the Android runtime's documented proot command."
echo "No Android boot/system partitions were accessed."
