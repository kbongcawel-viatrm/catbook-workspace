#!/data/data/com.termux/files/usr/bin/bash
# Diagnose Termux execution, Git helper, Alpine rootfs, and PRoot issues.
# Keep all device probes consolidated in this file; do not run apk update here.
set -u

ROOT="\${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="\${PREFIX:-/data/data/com.termux/files/usr}"
TOYBOX="/system/bin/toybox"
GETPROP="/system/bin/getprop"

unset LD_PRELOAD

say() { printf '%s\n' "$*"; }
toy() {
  if [[ -x "$TOYBOX" ]]; then
    "$TOYBOX" "$@" 2>&1
  else
    say "ANDROID_TOYBOX_UNAVAILABLE"
    return 127
  fi
}
stat_path() {
  path="$1"
  if [[ -e "$path" || -L "$path" ]]; then
    toy stat -c 'mode=%a perms=%A owner=%u:%g type=%F path=%n' "$path"
  else
    say "MISSING: $path"
  fi
}
probe_exec() {
  label="$1"
  binary="$2"
  shift 2
  if [[ ! -e "$binary" && ! -L "$binary" ]]; then
    say "MISSING EXECUTABLE: $label ($binary)"
    return 0
  fi
  stat_path "$binary"
  if [[ ! -x "$binary" ]]; then
    say "NOT EXECUTABLE (access check): $label ($binary)"
    return 0
  fi
  "$binary" "$@" >/dev/null 2>&1
  rc=$?
  if [[ "$rc" -eq 0 ]]; then
    say "EXECUTION PASS: $label"
  else
    say "EXECUTION FAIL: $label exit=$rc"
  fi
}
android_abi="unknown"
if [[ -x "$GETPROP" ]]; then
  android_abi="$("$GETPROP" ro.product.cpu.abi 2>/dev/null || printf unknown)"
fi
case "$android_abi" in
  *arm64*) repo_arch="aarch64" ;;
  *arm*|unknown) repo_arch="armv7" ;;
  *) repo_arch="unknown" ;;
esac
APK_URL="https://dl-cdn.alpinelinux.org/alpine/v3.25/main/$repo_arch/APKINDEX.tar.gz"

say "=== Runtime context ==="
say "HOME=$HOME"
say "PREFIX=$PREFIX_DIR"
say "PWD=$PWD"
say "BASH=$BASH"
say "Android ABI=$android_abi"
say "Android kernel=$(toy uname -m 2>/dev/null || printf unknown)"
say "Termux dpkg architecture (read-only):"
if [[ -x "$PREFIX_DIR/bin/dpkg" ]]; then
  "$PREFIX_DIR/bin/dpkg" --print-architecture 2>&1
else
  say "dpkg executable unavailable"
fi
say "PATH=$PATH"
say "LD_PRELOAD=\${LD_PRELOAD-<unset>}"
say "GIT_EXEC_PATH env=\${GIT_EXEC_PATH-<unset>}"

say ""
say "=== Android system-tool availability ==="
probe_exec "Android Toybox" "$TOYBOX" --help
stat_path /system/bin
stat_path "$TOYBOX"
stat_path "$GETPROP"

say ""
say "=== Termux executable modes and execution ==="
for name in bash git curl proot tar dpkg; do
  binary="$PREFIX_DIR/bin/$name"
  stat_path "$binary"
  if [[ -x "$binary" ]]; then
    case "$name" in
      bash) probe_exec "Termux bash" "$binary" --version ;;
      git) probe_exec "Termux git" "$binary" --version ;;
      curl) probe_exec "Termux curl" "$binary" --version ;;
      proot) probe_exec "Termux proot" "$binary" --version ;;
      tar) probe_exec "Termux tar" "$binary" --version ;;
      dpkg) probe_exec "Termux dpkg" "$binary" --version ;;
    esac
  else
    say "ACCESS CHECK FAILED: $binary"
  fi
done

say ""
say "=== Git fetch-helper diagnostics ==="
GIT="$PREFIX_DIR/bin/git"
GIT_CORE=""
if [[ -x "$GIT" ]]; then
  GIT_CORE="$("$GIT" --exec-path 2>/dev/null)"
  say "git --exec-path: \${GIT_CORE:-<failed>}"
else
  say "Git cannot be executed; skipping helper lookup."
fi
if [[ -n "${GIT_EXEC_PATH:-}" ]]; then
  say "GIT_EXEC_PATH override is set; Git may use it instead of its compiled-in path."
  GIT_CORE="$GIT_EXEC_PATH"
fi
if [[ -n "$GIT_CORE" ]]; then
  for helper in git-fetch git-remote-https git-remote-http git-credential; do
    stat_path "$GIT_CORE/$helper"
    if [[ -e "$GIT_CORE/$helper" || -L "$GIT_CORE/$helper" ]]; then
      if [[ -x "$GIT_CORE/$helper" ]]; then
        say "HELPER EXEC BIT: $GIT_CORE/$helper"
      else
        say "HELPER NOT EXECUTABLE: $GIT_CORE/$helper"
      fi
    fi
  done
fi
say "Git-related environment:"
for var in GIT_EXEC_PATH GIT_DIR GIT_WORK_TREE GIT_CONFIG_SYSTEM GIT_CONFIG_GLOBAL; do
  if [[ -n "\${!var-}" ]]; then say "$var=\${!var}"; else say "$var=<unset>"; fi
done

say ""
say "=== /data mount options ==="
while IFS= read -r mount_line; do
  case "$mount_line" in
    *" /data "*) say "$mount_line" ;;
  esac
done < /proc/mounts
say "=== Relevant executable filesystem paths ==="
for p in "$PREFIX_DIR" "$PREFIX_DIR/bin" "$PREFIX_DIR/libexec" "$HOME" "$ROOT"; do
  stat_path "$p"
done

say ""
say "=== Termux network probe (HEAD only) ==="
CURL="$PREFIX_DIR/bin/curl"
if [[ -x "$CURL" ]]; then
  "$CURL" -IL --connect-timeout 10 --max-time 20 "$APK_URL" 2>&1
  say "TERMUX_CURL_EXIT=$?"
else
  say "SKIP: Termux curl is not executable."
fi
say "Alpine repository probe architecture=$repo_arch url=$APK_URL"

say ""
say "=== Alpine rootfs and directory permissions ==="
for p in "$ROOT" "$ROOT/bin" "$ROOT/lib" "$ROOT/lib/apk" "$ROOT/lib/apk/db" \
         "$ROOT/var" "$ROOT/var/cache" "$ROOT/var/cache/apk" \
         "$ROOT/usr" "$ROOT/usr/share" "$ROOT/usr/share/zoneinfo"; do
  stat_path "$p"
done

say ""
say "=== Alpine /bin contents ==="
if [[ -d "$ROOT/bin" ]]; then
  toy ls -la "$ROOT/bin"
else
  say "MISSING: $ROOT/bin"
fi

say ""
say "=== Alpine shell, BusyBox, and APK ==="
for p in "$ROOT/bin/sh" "$ROOT/bin/busybox" "$ROOT/sbin/apk"; do
  stat_path "$p"
  if [[ -L "$p" ]]; then
    say "SYMLINK TARGET: $(toy readlink "$p")"
  fi
done
if [[ ! -x "$ROOT/bin/busybox" ]]; then
  say "SKIP: PRoot identity/write tests; Alpine BusyBox is missing or not executable."
  exit 0
fi

say ""
say "=== PRoot identity and write probes ==="
PROOT="$PREFIX_DIR/bin/proot"
if [[ ! -x "$PROOT" ]]; then
  say "SKIP: PRoot identity/write tests; Termux PRoot is not executable."
  exit 0
fi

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
' 2>&1
say "PRoot write-probe exit=$?"
say "=== Diagnostics finished. No apk commands were run. ==="
exit 0
