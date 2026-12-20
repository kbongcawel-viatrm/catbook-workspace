#!/data/data/com.termux/files/usr/bin/bash
# Read-only diagnostics for incomplete Alpine rootfs and PRoot permission failures.
set -u

ROOT="${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"

printf '%s\n' "=== Termux identity ==="
id || true

printf '\n%s\n' "=== Alpine rootfs and directory permissions ==="
for path in \
  "$ROOT" "$ROOT/bin" "$ROOT/lib" "$ROOT/lib/apk" "$ROOT/lib/apk/db" \
  "$ROOT/usr" "$ROOT/usr/share" "$ROOT/usr/share/zoneinfo" "$ROOT/var"; do
  if [[ -e "$path" || -L "$path" ]]; then
    ls -ld "$path"
  else
    printf 'MISSING: %s\n' "$path"
  fi
done

printf '\n%s\n' "=== Alpine /bin contents ==="
if [[ -d "$ROOT/bin" ]]; then
  ls -la "$ROOT/bin" 2>&1 | head -80
else
  echo "MISSING: $ROOT/bin"
fi

printf '\n%s\n' "=== Shell and BusyBox checks ==="
guest_executable() {
  local path="$1" target resolved
  if [[ -L "$path" ]]; then
    target="$(readlink "$path" 2>/dev/null || true)"
    if [[ "$target" = /* ]]; then
      resolved="$ROOT$target"
    else
      resolved="$(dirname "$path")/$target"
    fi
    [[ -f "$resolved" && -x "$resolved" ]]
  else
    [[ -f "$path" && -x "$path" ]]
  fi
}

for path in "$ROOT/bin/sh" "$ROOT/bin/ash" "$ROOT/bin/busybox" \
            "$ROOT/usr/bin/busybox" "$ROOT/sbin/apk"; do
  if [[ -e "$path" || -L "$path" ]]; then
    ls -la "$path"
    if guest_executable "$path"; then
      printf "EXECUTABLE IN ROOTFS: %s\\n" "$path"
    else
      printf "NOT EXECUTABLE IN ROOTFS: %s\\n" "$path"
    fi
    if [[ -L "$path" ]]; then
      printf "SYMLINK TARGET: %s\\n" "$(readlink "$path" 2>/dev/null || true)"
    fi
  else
    printf "MISSING: %s\\n" "$path"
  fi
done

printf '\n%s\n' "=== Storage capacity ==="
df -h "$HOME" 2>&1 || true

PROOT="$PREFIX_DIR/bin/proot"
if [[ ! -x "$PROOT" ]]; then
  PROOT="$(command -v proot 2>/dev/null || true)"
fi
if [[ -z "$PROOT" || ! -x "$PROOT" ]]; then
  printf '\nERROR: proot not found. Install it with: pkg install proot\n' >&2
  exit 1
fi

if ! guest_executable "$ROOT/bin/sh"; then
  printf '\nSKIP: PRoot identity/write tests; Alpine /bin/sh or its rootfs target is missing/not executable.\n'
  printf 'The rootfs appears incomplete. Preserve this output; do not run apk yet.\n'
  exit 0
fi

printf '\n%s\n' "=== PRoot identity and write tests ==="
# Avoid Termux termux-exec rewriting paths intended for the PRoot guest.
unset LD_PRELOAD

"$PROOT" -0 -r "$ROOT" -w / /bin/busybox sh -c '
  echo "Identity:"
  /bin/busybox id 2>&1 || true
  echo
  echo "Directory permissions:"
  for d in / /tmp /lib/apk /lib/apk/db /usr/share/zoneinfo; do
    if [ -d "$d" ]; then /bin/busybox ls -ld "$d" 2>&1; else echo "MISSING DIRECTORY: $d"; fi
  done
  test_write() {
    target="$1"; label="$2"
    if /bin/busybox touch "$target" 2>&1; then
      echo "PASS: $label"
      /bin/busybox rm -f "$target"
    else echo "FAIL: $label"; fi
  }
  echo
  echo "Write tests (errors visible):"
  test_write /tmp/proot-diagnostic-test "temporary directory"
  test_write /lib/apk/proot-diagnostic-test "APK directory"
  test_write /lib/apk/db/proot-diagnostic-test "APK database directory"
  test_write /usr/share/zoneinfo/proot-diagnostic-test "zoneinfo directory"
'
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
