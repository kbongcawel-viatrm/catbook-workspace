#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/scripts/install-alpine.sh"
[[ -x "$SCRIPT" ]]
bash -n "$SCRIPT"
help="$(bash "$SCRIPT" --help)"
grep -q -- '--dry-run' <<<"$help"
grep -q -- '--gui' <<<"$help"
# Verify a non-Termux host is rejected before any mutation.
if PREFIX="" bash "$SCRIPT" --dry-run >/dev/null 2>&1; then
  echo "Expected non-Termux environment check to fail." >&2
  exit 1
fi
printf '%s\n' 'Sanity checks passed.'
