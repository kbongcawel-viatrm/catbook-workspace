#!/data/data/com.termux/files/usr/bin/bash
# Read-only diagnostics for Alpine/PRoot permission failures.
set -u

ROOT="${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"

printf '%s\n' "=== Termux identity ==="
id || true

printf '\n%s\n' "=== Alpine directory permissions ==="
for path in \
  "$ROOT" \
  "$ROOT/lib" \
  "$ROOT/lib/apk" \
  "$ROOT/lib/apk/db" \
  "$ROOT/usr" \
  "$ROOT/usr/share" \
  "$ROOT/usr/share/zoneinfo" \
  "$ROOT/var"; do
  if [[ -e "$path" ]]; then
    ls -ld "$path"
  else
    printf 'MISSING: %s\n' "$path"
  fi
done

PROOT="$PREFIX_DIR/bin/proot"
if [[ ! -x "$PROOT" ]]; then
  PROOT="$(command -v proot 2>/dev/null || true)"
fi
if [[ -z "$PROOT" || ! -x "$PROOT" ]]; then
  printf '\nERROR: proot not found. Install it with: pkg install proot\n' >&2
  exit 1
fi
if [[ ! -x "$ROOT/bin/sh" ]]; then
  printf '\nERROR: Alpine shell not found at %s/bin/sh\n' "$ROOT" >&2
  exit 1
fi

printf '\n%s\n' "=== PRoot identity and write tests ==="
# Termux's termux-exec preload can rewrite paths intended for the PRoot guest.
unset LD_PRELOAD

"$PROOT" -0 -r "$ROOT" -w / /bin/sh -c '
  echo "Identity:"
  id

  echo
  echo "Directory permissions:"
  ls -ld / /lib/apk /lib/apk/db /usr/share/zoneinfo /tmp 2>&1 || true

  test_write() {
    target="$1"
    label="$2"
    if touch "$target" 2>/dev/null; then
      echo "PASS: $label"
      rm -f "$target"
    else
      echo "FAIL: $label"
    fi
  }

  echo
  echo "Write tests:"
  test_write /tmp/proot-diagnostic-test "temporary directory"
  test_write /lib/apk/proot-diagnostic-test "APK directory"
  test_write /lib/apk/db/proot-diagnostic-test "APK database directory"
  test_write /usr/share/zoneinfo/proot-diagnostic-test "zoneinfo directory"
'
