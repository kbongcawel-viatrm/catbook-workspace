#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/scripts/install-alpine.sh"
DIAGNOSTIC="$ROOT/scripts/diagnose-proot.sh"
[[ -f "$DIAGNOSTIC" ]]
bash -n "$DIAGNOSTIC"
grep -q 'LD_VALUE="${LD_PRELOAD-}"' "$DIAGNOSTIC"
! grep -q '^unset LD_PRELOAD' "$DIAGNOSTIC"
! grep -q '^export PATH=' "$DIAGNOSTIC"
grep -q 'targetSdk=' "$DIAGNOSTIC"
grep -q 'TERMUX_APP__APK_RELEASE' "$DIAGNOSTIC"
grep -q 'dpkg-query' "$DIAGNOSTIC"
grep -q 'apt-cache" policy' "$DIAGNOSTIC"
grep -q 'Active APT source files' "$DIAGNOSTIC"
grep -q 'git --exec-path' "$DIAGNOSTIC"
grep -q 'Alpine rootfs inspection' "$DIAGNOSTIC"
grep -q 'intentionally does not start PRoot' "$DIAGNOSTIC"
grep -q 'df -h' "$DIAGNOSTIC"
[[ -x "$SCRIPT" ]]
bash -n "$SCRIPT"
help="$(bash "$SCRIPT" --help)"
grep -q -- '--dry-run' <<<"$help"
grep -q -- '--gui' <<<"$help"
# Architecture mapping must cover this device's 32-bit Termux ABI and 64-bit Termux.
grep -q 'arm:armv7l|arm:armv8l|arm:arm' "$SCRIPT"
grep -q 'ARCH=armv7' "$SCRIPT"
grep -q 'ARCH=aarch64' "$SCRIPT"
# Alpine minirootfs may not contain /usr/bin/env; use its /bin/sh for environment setup.
! grep -q '^[[:space:]]*/usr/bin/env' "$SCRIPT"
grep -q 'export HOME=/root TERM=' "$SCRIPT"
# Both installer PRoot entry points must clear Termux's path-rewriting preload.
grep -q 'unset LD_PRELOAD' "$SCRIPT"
grep -q 'PATH=/sbin:/usr/sbin:/bin:/usr/bin' "$SCRIPT"
# Verify a non-Termux host is rejected before any mutation.
if PREFIX="" bash "$SCRIPT" --dry-run >/dev/null 2>&1; then
  echo "Expected non-Termux environment check to fail." >&2
  exit 1
fi
printf '%s\n' 'Sanity checks passed.'
