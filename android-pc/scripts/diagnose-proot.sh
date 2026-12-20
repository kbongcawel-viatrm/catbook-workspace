#!/data/data/com.termux/files/usr/bin/bash
# Diagnose Alpine/PRoot failures from Termux. Keep all device probes in this file.
set -u
ROOT="\${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="\${PREFIX:-/data/data/com.termux/files/usr}"
APK_URL="https://dl-cdn.alpinelinux.org/alpine/v3.25/main/aarch64/APKINDEX.tar.gz"
unset LD_PRELOAD

printf '%s\n' "=== Termux identity and architecture ==="
id || true
printf 'uname: '; uname -m || true
printf 'dpkg: '; dpkg --architecture 2>/dev/null || true
printf 'PREFIX: %s\n' "$PREFIX_DIR"
printf 'proot: '; proot --version 2>&1 | head -1 || true

printf '\n%s\n' "=== Termux network probe ==="
if command -v curl >/dev/null 2>&1; then
  curl -IL --connect-timeout 10 --max-time 20 "$APK_URL" 2>&1
  printf 'Termux curl exit: %s\n' "$?"
else
  echo "SKIP: curl is not installed in Termux."
fi

printf '\n%s\n' "=== Alpine rootfs and directory permissions ==="
for path in "$ROOT" "$ROOT/bin" "$ROOT/lib" "$ROOT/lib/apk" "$ROOT/lib/apk/db" "$ROOT/var" "$ROOT/var/cache" "$ROOT/var/cache/apk" "$ROOT/usr" "$ROOT/usr/share" "$ROOT/usr/share/zoneinfo"; do
  if [[ -e "$path" || -L "$path" ]]; then ls -ld "$path" 2>&1
  else printf 'MISSING: %s\n' "$path"; fi
done

printf '\n%s\n' "=== Alpine /bin contents ==="
if [[ -d "$ROOT/bin" ]]; then ls -la "$ROOT/bin" 2>&1 | head -80; else echo "MISSING: $ROOT/bin"; fi

printf '\n%s\n' "=== Alpine executable and symlink checks ==="
for path in "$ROOT/bin/sh" "$ROOT/bin/busybox" "$ROOT/sbin/apk"; do
  if [[ -e "$path" || -L "$path" ]]; then
    ls -l "$path"
    if [[ -x "$path" ]]; then echo "HOST EXECUTABLE BIT: $path"; else echo "HOST NOT EXECUTABLE: $path"; fi
    if [[ -L "$path" ]]; then printf 'SYMLINK TARGET: '; readlink "$path" || true; fi
  else echo "MISSING: $path"; fi
done

printf '\n%s\n' "=== Storage capacity ==="
df -h "$HOME" 2>&1 || true

PROOT="$PREFIX_DIR/bin/proot"
if [[ ! -x "$PROOT" ]]; then PROOT="$(command -v proot 2>/dev/null || true)"; fi
if [[ -z "$PROOT" || ! -x "$PROOT" ]]; then
  echo "ERROR: PRoot is not installed. Run: pkg install proot" >&2
  exit 1
fi
if [[ ! -x "$ROOT/bin/busybox" ]]; then
  echo "ERROR: Alpine /bin/busybox is missing or not executable; rootfs is incomplete." >&2
  exit 0
fi

printf '\n%s\n' "=== PRoot identity, permissions, and write probes ==="
"$PROOT" -0 -r "$ROOT" -w / /bin/busybox sh -c '
  export PATH=/sbin:/usr/sbin:/bin:/usr/bin
  echo "--- guest identity ---"
  /bin/busybox id 2>&1 || true
  echo "--- guest directory permissions ---"
  for d in / /tmp /lib/apk /lib/apk/db /var/cache/apk /usr/share/zoneinfo; do
    if [ -d "$d" ]; then /bin/busybox ls -ld "$d" 2>&1
    else echo "MISSING DIRECTORY: $d"; fi
  done
  test_write() {
    target="$1"; label="$2"
    if /bin/busybox touch "$target" 2>&1; then
      echo "PASS: $label"
      /bin/busybox rm -f "$target"
    else echo "FAIL: $label"; fi
  }
  test_write /tmp/proot-diagnostic-test "temporary directory"
  test_write /lib/apk/proot-diagnostic-test "APK directory"
  test_write /lib/apk/db/proot-diagnostic-test "APK database directory"
  test_write /var/cache/apk/proot-diagnostic-test "APK cache directory"
  test_write /usr/share/zoneinfo/proot-diagnostic-test "zoneinfo directory"
  echo "--- guest network probe (BusyBox wget) ---"
  if /bin/busybox wget -T 12 -S -O /dev/null "https://dl-cdn.alpinelinux.org/alpine/v3.25/main/aarch64/APKINDEX.tar.gz" 2>&1; then
    echo "PASS: guest wget"
  else echo "FAIL: guest wget (see preceding network error)"; fi
  echo "--- APK update probe ---"
  if [ -x /sbin/apk ]; then
    /sbin/apk -vv update
    rc=$?
    echo "APK_UPDATE_EXIT=$rc"
  else echo "SKIP: /sbin/apk missing or not executable"; fi
' 2>&1
PROOT_RC=$?
printf '\nPRoot diagnostic command exit: %s\n' "$PROOT_RC"
echo "=== End diagnostics. apk update may write APK indexes/cache; other probes clean up their temporary files. ==="
exit 0
