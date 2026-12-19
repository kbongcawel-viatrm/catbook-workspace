#!/usr/bin/env bash
set -euo pipefail
SCRIPT="$(cd "$(dirname "$0")" && pwd)/ubuntu.sh"
bash -n "$SCRIPT"
grep -q 'adb connect "$SERIAL"' "$SCRIPT"
grep -q 'pm disable-user --user 0' "$SCRIPT"
if grep -Eq 'pm[[:space:]]+uninstall|adb[[:space:]].*uninstall' "$SCRIPT"; then
  echo "Unsafe uninstall command found" >&2
  exit 1
fi
grep -q '192.168.2.239' "$SCRIPT"
grep -q 'disabled-by-this-script.txt' "$SCRIPT"
echo "Static checks passed."
