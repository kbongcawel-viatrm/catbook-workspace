#!/usr/bin/env bash
set -Eeuo pipefail

# Read-only inspection. No device settings are changed.
ADB_SERIAL="${ADB_SERIAL:-192.168.2.239:5555}"
ADB_BIN="${ADB_BIN:-adb}"

command -v "$ADB_BIN" >/dev/null 2>&1 || {
  echo "ERROR: adb not found. Install Android platform-tools." >&2
  exit 127
}

echo "== ADB preflight (read-only) =="
echo "Target: $ADB_SERIAL"
"$ADB_BIN" connect "$ADB_SERIAL" >/dev/null
state=$("$ADB_BIN" -s "$ADB_SERIAL" get-state 2>/dev/null || true)
if [[ "$state" != "device" ]]; then
  echo "ERROR: ADB target is not authorized/connected (state: ${state:-unknown})." >&2
  echo "Check the TV for the USB debugging authorization prompt." >&2
  exit 2
fi

run() {
  local label=$1 command=$2
  printf '\n--- %s ---\n' "$label"
  "$ADB_BIN" -s "$ADB_SERIAL" shell "$command" 2>&1 || true
}

run "Device identity" 'getprop ro.product.brand; getprop ro.product.model; getprop ro.product.device; getprop ro.board.platform'
run "Android version" 'getprop ro.build.version.release; getprop ro.build.version.sdk'
run "CPU ABI list" 'getprop ro.product.cpu.abi; getprop ro.product.cpu.abilist; getprop ro.product.cpu.abilist64'
run "Kernel architecture" 'uname -a; getconf LONG_BIT 2>/dev/null || true'
run "Storage" 'df -h /data /sdcard 2>/dev/null; df -h'
run "Mounts" 'mount'
run "Identity/root availability" 'id; command -v su || true'
run "Network" 'ip addr 2>/dev/null || ifconfig 2>/dev/null || true; ip route 2>/dev/null || true'
run "Terminal runtime hints" 'pm list packages 2>/dev/null | grep -Ei "termux|linux|proot" || true'

echo
echo "Preflight complete. Diagnostic only; no changes were made."
