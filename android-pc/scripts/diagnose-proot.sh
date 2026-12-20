#!/data/data/com.termux/files/usr/bin/bash
# Diagnose Alpine/PRoot failures from Termux. Keep all device probes in this file.
set -u
ROOT="${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"
APK_URL="https://dl-cdn.alpinelinux.org/alpine/v3.25/main/aarch64/APKINDEX.tar.gz"

# A previous PRoot session can leave PATH/LD_PRELOAD pointing at guest libraries.
unset LD_PRELOAD
export PATH="$PREFIX_DIR/bin:/system/bin:/system/xbin"

say() { printf '%s\n' "$*"; }
host_cmd() {
  name="$1"
  path="$PREFIX_DIR/bin/$name"
  if [[ -x "$path" ]]; then
    if "$path" --version >/dev/null 2>&1; then
      say "HOST OK: $path"
      return 0
    fi
    say "HOST EXECUTION FAILED: $path (executable bit exists, invocation failed)"
    return 1
  fi
  say "HOST NOT EXECUTABLE: $path"
  return 1
}
android_ls() {
  if [[ -x /system/bin/toybox ]]; then /system/bin/toybox ls "$@" 2>&1
  else say "SKIP ls: /system/bin/toybox unavailable"; fi
}

say "=== Termux environment ==="
if [[ -x /system/bin/toybox ]]; then say "uid: $(/system/bin/toybox id 2>&1)"; else say "uid: unavailable"; fi
say "PREFIX: $PREFIX_DIR"
say "HOME: $HOME"
say "PATH: $PATH"
say "LD_PRELOAD: ${LD_PRELOAD-<unset>}"
say "BASH: $BASH"
say "Architecture:"
if [[ -x /system/bin/toybox ]]; then /system/bin/toybox uname -m 2>&1; fi

say ""
say "=== Termux executable checks ==="
for name in bash curl proot tar ls head df; do host_cmd "$name" || true; done
say "Termux bin directory (Android toybox):"
android_ls -ld "$PREFIX_DIR" "$PREFIX_DIR/bin" "$PREFIX_DIR/bin/bash" "$PREFIX_DIR/bin/curl" "$PREFIX_DIR/bin/proot"

say ""
say "=== Termux network probe ==="
if [[ -x "$PREFIX_DIR/bin/curl" ]]; then
  "$PREFIX_DIR/bin/curl" -IL --connect-timeout 10 --max-time 20 "$APK_URL" 2>&1
  say "Termux curl exit: $?"
else
  say "SKIP: Termux curl is missing or not executable."
fi

say ""
say "=== Alpine rootfs and directory permissions ==="
for path in "$ROOT" "$ROOT/bin" "$ROOT/lib" "$ROOT/lib/apk" "$ROOT/lib/apk/db" "$ROOT/var" "$ROOT/var/cache" "$ROOT/var/cache/apk" "$ROOT/usr" "$ROOT/usr/share" "$ROOT/usr/share/zoneinfo"; do
  if [[ -e "$path" || -L "$path" ]]; then
    android_ls -ld "$path"
  else say "MISSING: $path"; fi
done

say ""
say "=== Alpine /bin contents ==="
if [[ -d "$ROOT/bin" ]]; then android_ls -la "$ROOT/bin"; else say "MISSING: $ROOT/bin"; fi

say ""
say "=== Alpine executable and symlink checks ==="
for path in "$ROOT/bin/sh" "$ROOT/bin/busybox" "$ROOT/sbin/apk"; do
  if [[ -e "$path" || -L "$path" ]]; then
    android_ls -l "$path"
    if [[ -x "$path" ]]; then say "HOST EXECUTABLE BIT: $path"; else say "HOST NOT EXECUTABLE: $path"; fi
    if [[ -L "$path" ]]; then say "SYMLINK TARGET: $(/system/bin/toybox readlink "$path" 2>&1)"; fi
  else say "MISSING: $path"; fi
done

say ""
say "=== Storage capacity ==="
if [[ -x /system/bin/toybox ]]; then /system/bin/toybox df -h "$HOME" 2>&1; fi

PROOT="$PREFIX_DIR/bin/proot"
if [[ ! -x "$PROOT" ]]; then
  say "ERROR: PRoot is missing or not executable at $PROOT"
  exit 0
fi
if [[ ! -x "$ROOT/bin/busybox" ]]; then
  say "ERROR: Alpine /bin/busybox is missing or not executable; rootfs is incomplete."
  exit 0
fi

say ""
say "=== PRoot identity, permissions, and write probes ==="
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
  echo "--- APK update probe ---"
  if [ -x /sbin/apk ]; then
    /sbin/apk -vv update
    echo "APK_UPDATE_EXIT=$?"
  else echo "SKIP: /sbin/apk missing or not executable"; fi
' 2>&1
PROOT_RC=$?
say ""
say "PRoot diagnostic command exit: $PROOT_RC"
say "=== End diagnostics. APK update may write indexes/cache; other probes clean up temporary files. ==="
exit 0
