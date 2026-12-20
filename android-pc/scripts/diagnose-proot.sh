#!/data/data/com.termux/files/usr/bin/bash
# Non-destructive Termux/Alpine diagnostic. Never unset LD_PRELOAD.
set -u
ROOT="\${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="\${PREFIX:-/data/data/com.termux/files/usr}"
TOYBOX=/system/bin/toybox
DUMPSYS=/system/bin/dumpsys
LD_VALUE="\${LD_PRELOAD-}"
say() { printf '%s\n' "$*"; }
android() { LD_PRELOAD= LD_LIBRARY_PATH= PATH=/system/bin "$@"; }
android_file() {
  if [[ -e "$1" || -L "$1" ]]; then
    android "$TOYBOX" stat -c 'mode=%a perms=%A owner=%u:%g type=%F path=%n' "$1" 2>&1
  else say "MISSING: $1"; fi
}
say "=== Termux session ==="
say "HOME=$HOME"
say "PREFIX=$PREFIX_DIR"
say "PATH=$PATH"
say "LD_PRELOAD=\${LD_VALUE:-<unset>}"
if [[ -n "$LD_VALUE" ]]; then
  case "$LD_VALUE" in *termux-exec*) say "TERMUX_EXEC_PRELOAD=PRESENT";; *) say "TERMUX_EXEC_PRELOAD=NONSTANDARD";; esac
else
  say "WARNING: LD_PRELOAD is unset. Exit Termux completely and reopen it before host-side tests."
fi
say ""
say "=== Android package identity ==="
if [[ -x "$DUMPSYS" && -x "$TOYBOX" ]]; then
  android "$DUMPSYS" package com.termux 2>/dev/null |
    android "$TOYBOX" grep -E 'versionName=|versionCode=|targetSdk=|installerPackageName=|codePath=|dataDir=' |
    android "$TOYBOX" head -20
  say "Installer metadata:"
  android /system/bin/pm list packages -i com.termux 2>&1
  say "Android SDK: $(android /system/bin/getprop ro.build.version.sdk 2>/dev/null)"
  say "Android ABI list: $(android /system/bin/getprop ro.product.cpu.abilist 2>/dev/null)"
  say "Android primary ABI: $(android /system/bin/getprop ro.product.cpu.abi 2>/dev/null)"
else say "Android dumpsys/toybox unavailable"; fi
say ""
say "=== Termux app environment markers ==="
for name in TERMUX_APP__APK_RELEASE TERMUX_APP__APP_VERSION_NAME TERMUX_APP__TARGET_SDK TERMUX_EXEC__PROC_SELF_EXE TERMUX_EXEC__SYSTEM_LINKER_EXEC__MODE; do
  eval 'value=\${'"$name"'-}'
  say "$name=\${value:-<unset>}"
done
say ""
say "=== Termux package metadata ==="
if [[ -n "$LD_VALUE" ]]; then
  if [[ -x "$PREFIX_DIR/bin/termux-info" ]]; then "$PREFIX_DIR/bin/termux-info" 2>&1; else say "termux-info not installed"; fi
  if [[ -x "$PREFIX_DIR/bin/dpkg-query" ]]; then
    "$PREFIX_DIR/bin/dpkg-query" -W -f='\${binary:Package} \${Version}\n' proot termux-exec termux-tools proot-distro 2>&1 || true
  fi
  if [[ -x "$PREFIX_DIR/bin/apt-cache" ]]; then
    "$PREFIX_DIR/bin/apt-cache" policy proot termux-exec termux-tools proot-distro 2>&1 || true
  fi
else say "SKIPPED: normal Termux login environment is required."; fi
say ""
say "=== Active APT sources ==="
for source in "$PREFIX_DIR/etc/apt/sources.list" "$PREFIX_DIR/etc/apt/sources.list.d"; do
  if [[ -f "$source" ]]; then
    say "--- $source ---"; android "$TOYBOX" cat "$source" 2>&1
  elif [[ -d "$source" ]]; then
    say "--- $source ---"; android "$TOYBOX" ls -la "$source" 2>&1
    for entry in "$source"/*; do [[ -f "$entry" ]] || continue; say "--- $entry ---"; android "$TOYBOX" cat "$entry" 2>&1; done
  fi
done
say ""
say "=== Termux binary execution checks ==="
if [[ -n "$LD_VALUE" ]]; then
  for name in bash git curl proot tar dpkg; do
    binary="$PREFIX_DIR/bin/$name"
    if [[ -x "$binary" ]]; then
      if output="$("$binary" --version 2>&1)"; then
        first_line="\${output%%$'\n'*}"
        say "EXECUTION PASS: $name"; say "$first_line"
      else rc=$?; say "EXECUTION FAIL: $name exit=$rc"; say "$output"; fi
    else say "MISSING/NOT EXECUTABLE: $binary"; fi
  done
  say "Termux package architecture:"
  "$PREFIX_DIR/bin/dpkg" --print-architecture 2>&1 || true
else say "SKIPPED: LD_PRELOAD is absent; execution errors would be misleading."; fi
say ""
say "=== Git helper permissions ==="
if [[ -n "$LD_VALUE" && -x "$PREFIX_DIR/bin/git" ]]; then
  git_exec_path="$("$PREFIX_DIR/bin/git" --exec-path 2>/dev/null || true)"
  say "GIT_EXEC_PATH=\${git_exec_path:-<unavailable>}"
  if [[ -n "$git_exec_path" ]]; then for helper in git-fetch git-remote-https git-remote-http; do android_file "$git_exec_path/$helper"; done; fi
else say "SKIPPED: normal Termux environment is not available."; fi
say ""
say "=== Android /data mount ==="
if [[ -r /proc/mounts ]]; then while IFS= read -r line; do case "$line" in *" /data "*) say "$line";; esac; done < /proc/mounts; fi
say ""
say "=== Alpine rootfs files (Android Toybox; no PRoot) ==="
for path in "$ROOT" "$ROOT/bin" "$ROOT/bin/sh" "$ROOT/bin/busybox" "$ROOT/sbin/apk" "$ROOT/etc/apk/arch" "$ROOT/etc/apk/repositories" "$ROOT/lib/apk/db" "$ROOT/var/cache/apk" "$ROOT/usr/share/zoneinfo"; do android_file "$path"; done
if [[ -f "$ROOT/etc/apk/arch" ]]; then say "Alpine APK architecture:"; android "$TOYBOX" cat "$ROOT/etc/apk/arch" 2>&1; fi
if [[ -f "$ROOT/etc/apk/repositories" ]]; then say "Alpine repositories:"; android "$TOYBOX" cat "$ROOT/etc/apk/repositories" 2>&1; fi
say "Storage:"; android "$TOYBOX" df -h "$HOME" 2>&1
say ""
say "=== Network probe (Termux curl; no rootfs writes) ==="
if [[ -n "$LD_VALUE" && -x "$PREFIX_DIR/bin/curl" ]]; then
  "$PREFIX_DIR/bin/curl" -IL --connect-timeout 8 --max-time 15 https://dl-cdn.alpinelinux.org/alpine/v3.25/releases/armv7/alpine-minirootfs-3.25.1-armv7.tar.gz 2>&1
  say "CURL_EXIT=$?"
else say "SKIPPED: normal Termux environment is not available."; fi
say ""
say "=== Safety ==="
say "This diagnostic intentionally does not start PRoot."
say "No PRoot command was run."
say "No apk update/install/upgrade command was run."
say "No Alpine files were modified."
say "LD_PRELOAD was not changed."
say "=== End diagnostic ==="
exit 0
