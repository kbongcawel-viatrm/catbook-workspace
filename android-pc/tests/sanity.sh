#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/scripts/install-alpine.sh"
RECOVERY="$ROOT/scripts/recover-alpine.sh"
LAUNCHER="$ROOT/scripts/start-alpine.sh"
DIAGNOSTIC="$ROOT/scripts/diagnose-proot.sh"

[[ -f "$DIAGNOSTIC" && -f "$RECOVERY" && -f "$LAUNCHER" ]]
for candidate in "$SCRIPT" "$RECOVERY" "$LAUNCHER" "$DIAGNOSTIC"; do
  bash -n "$candidate"
done

grep -q 'LD_VALUE="\${LD_PRELOAD-}"' "$DIAGNOSTIC"
! grep -q '^unset LD_PRELOAD' "$DIAGNOSTIC"
! grep -q '^export PATH=' "$DIAGNOSTIC"
grep -q 'targetSdk=' "$DIAGNOSTIC"
grep -q 'pm list packages -i com.termux' "$DIAGNOSTIC"
grep -q 'ro.build.version.sdk' "$DIAGNOSTIC"
grep -q 'TERMUX_APP__APK_RELEASE' "$DIAGNOSTIC"
grep -q 'dpkg-query' "$DIAGNOSTIC"
grep -q 'apt-cache" policy' "$DIAGNOSTIC"
grep -q 'Active APT source files' "$DIAGNOSTIC"
grep -q 'git --exec-path' "$DIAGNOSTIC"
grep -q 'Alpine rootfs inspection' "$DIAGNOSTIC"
grep -q 'intentionally does not start PRoot' "$DIAGNOSTIC"
grep -q 'df -h' "$DIAGNOSTIC"

[[ -x "$SCRIPT" ]]
help="$(bash "$SCRIPT" --help)"
grep -q -- '--dry-run' <<<"$help"
grep -q -- '--gui' <<<"$help"

# This device is a 32-bit ARM Termux userland on a 64-bit-capable ARMv8 CPU.
grep -q 'arm:armv7l|arm:armv8l|arm:arm' "$SCRIPT"
grep -q 'ARCH=armv7' "$SCRIPT"
grep -q 'ARCH=aarch64' "$SCRIPT"

# Alpine minirootfs may not contain /usr/bin/env; use BusyBox/sh instead.
! grep -q '^[[:space:]]*/usr/bin/env' "$SCRIPT"
grep -q 'PATH=/sbin:/usr/sbin:/bin:/usr/bin' "$SCRIPT"

# Preserve the Termux parent environment; clear preload only in PRoot children.
! grep -q 'unset LD_PRELOAD' "$SCRIPT" "$RECOVERY" "$LAUNCHER"
grep -q 'LD_PRELOAD= "$PREFIX_DIR/bin/proot"' "$SCRIPT"
grep -q 'LD_PRELOAD= "$PROOT"' "$SCRIPT"
grep -q 'LD_PRELOAD= "$PROOT"' "$RECOVERY"
grep -q 'LD_PRELOAD= "$PROOT"' "$LAUNCHER"

# Reject a non-Termux environment before any mutation.
if PREFIX="" bash "$SCRIPT" --dry-run >/dev/null 2>&1; then
  echo "Expected non-Termux environment check to fail." >&2
  exit 1
fi
printf '%s\n' 'Sanity checks passed.'
