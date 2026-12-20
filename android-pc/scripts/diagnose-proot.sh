#!/data/data/com.termux/files/usr/bin/bash
# Non-destructive Termux/Alpine diagnostic.
# IMPORTANT: Do not unset LD_PRELOAD in this script. Termux may require
# termux-exec to launch binaries stored under $PREFIX on Android 10+.
set -u

ROOT="${ALPINE_DIR:-$HOME/alpine}"
PREFIX_DIR="${PREFIX:-/data/data/com.termux/files/usr}"
TOYBOX="/system/bin/toybox"
DUMPSYS="/system/bin/dumpsys"
LD_VALUE="${LD_PRELOAD-}"

say() { printf '%s\n' "$*"; }
android() {
  # Android system commands must use Android's PATH and not Termux wrappers.
  LD_PRELOAD= LD_LIBRARY_PATH= PATH=/system/bin "$@"
}
android_ls() {
  if [[ -x "$TOYBOX" ]]; then android "$TOYBOX" ls "$@" 2>&1
  else say "ANDROID TOYBOX UNAVAILABLE"; fi
}
android_stat() {
  if [[ -x "$TOYBOX" ]]; then android "$TOYBOX" stat -c 'mode=%a perms=%A owner=%u:%g type=%F path=%n' "$1" 2>&1
  else say "ANDROID TOYBOX UNAVAILABLE"; fi
}

say "=== Termux runtime (environment preserved) ==="
say "HOME=$HOME"
say "PREFIX=$PREFIX_DIR"
say "PATH=$PATH"
say "LD_PRELOAD=${LD_VALUE:-<unset>}"
if [[ -n "$LD_VALUE" ]]; then
  case "$LD_VALUE" in
    *termux-exec*) say "TERMUX_EXEC_PRELOAD=PRESENT" ;;
    *) say "TERMUX_EXEC_PRELOAD=NONSTANDARD ($LD_VALUE)" ;;
  esac
else
  say "WARNING: LD_PRELOAD IS UNSET."
  say "Do not run more Termux commands in this shell. Exit Termux completely and reopen it to restore the login environment."
fi

say ""
say "=== Android package identity ==="
if [[ -x "$DUMPSYS" && -x "$TOYBOX" ]]; then
  android "$DUMPSYS" package com.termux 2>/dev/null |
    android "$TOYBOX" grep -E 'versionName=|versionCode=|targetSdk=|installerPackageName=|codePath=|dataDir=' |
    android "$TOYBOX" head -20
else
  say "dumpsys/toybox unavailable"
fi
if [[ -x /system/bin/pm && -x "$TOYBOX" ]]; then
  say "Android package installer:"
  android /system/bin/pm list packages -i com.termux 2>&1
  say "Android SDK:"
  android /system/bin/getprop ro.build.version.sdk 2>&1
  say "Android ABI list:"
  android /system/bin/getprop ro.product.cpu.abilist 2>&1
  say "Android primary ABI:"
  android /system/bin/getprop ro.product.cpu.abi 2>&1
fi

say ""
say "=== Termux package metadata ==="
if [[ -n "$LD_VALUE" ]]; then
  if [[ -x "$PREFIX_DIR/bin/termux-info" ]]; then
    "$PREFIX_DIR/bin/termux-info" 2>&1
  else
    say "termux-info not installed"
  fi
else
  say "SKIPPED: host command checks require a fresh Termux session with its login LD_PRELOAD."
fi

say ""
say "=== Termux app and execution environment markers ==="
for var in TERMUX_APP__APK_RELEASE TERMUX_APP__APP_VERSION_NAME TERMUX_APP__TARGET_SDK TERMUX_EXEC__PROC_SELF_EXE TERMUX_EXEC__SYSTEM_LINKER_EXEC__MODE; do
  value="${!var-}"
  say "$var=${value:-<unset>}"
done

say ""
say "=== Installed Termux package versions and APT policy ==="
if [[ -n "$LD_VALUE" ]]; then
  if [[ -x "$PREFIX_DIR/bin/dpkg-query" ]]; then
    "$PREFIX_DIR/bin/dpkg-query" -W -f='${binary:Package} ${Version}\n' proot termux-exec termux-tools proot-distro python python-pip 2>&1 || true
  fi
  if [[ -x "$PREFIX_DIR/bin/apt-cache" ]]; then
    "$PREFIX_DIR/bin/apt-cache" policy proot termux-exec termux-tools proot-distro 2>&1 || true
  fi
else
  say "SKIPPED: restore Termux login environment first."
fi

say ""
say "=== Active APT source files ==="
for source_file in "$PREFIX_DIR/etc/apt/sources.list" "$PREFIX_DIR/etc/apt/sources.list.d"; do
  if [[ -f "$source_file" ]]; then
    say "--- $source_file ---"
    android "$TOYBOX" cat "$source_file" 2>&1
  elif [[ -d "$source_file" ]]; then
    say "--- $source_file ---"
    android_ls -la "$source_file"
    for nested_source in "$source_file"/*; do
      if [[ -f "$nested_source" ]]; then
        say "--- $nested_source ---"
        android "$TOYBOX" cat "$nested_source" 2>&1
      fi
    done
  fi
done

say ""
say "=== Termux binary execution checks ==="
if [[ -n "$LD_VALUE" ]]; then
  for name in bash git curl proot tar dpkg; do
    binary="$PREFIX_DIR/bin/$name"
    if [[ -x "$binary" ]]; then
      if output="$("$binary" --version 2>&1)"; then
        first_line="${output%%    else
      say "MISSING/NOT EXECUTABLE: $binary"
    fi
  done
  say "Termux architecture:"
  "$PREFIX_DIR/bin/dpkg" --print-architecture 2>&1 || true
else
  say "SKIPPED: LD_PRELOAD is absent; do not interpret access failures in this state."
fi

say ""
say "=== Git fetch helper ==="
if [[ -n "$LD_VALUE" && -x "$PREFIX_DIR/bin/git" ]]; then
  GIT_EXEC_PATH="$("$PREFIX_DIR/bin/git" --exec-path 2>/dev/null || true)"
  say "GIT_EXEC_PATH=${GIT_EXEC_PATH:-<unavailable>}"
  if [[ -n "$GIT_EXEC_PATH" ]]; then
    for helper in git-fetch git-remote-https git-remote-http; do
      android_stat "$GIT_EXEC_PATH/$helper"
      if [[ -x "$GIT_EXEC_PATH/$helper" ]]; then
        say "HELPER_EXECUTABLE=$GIT_EXEC_PATH/$helper"
      else
        say "HELPER_NOT_EXECUTABLE=$GIT_EXEC_PATH/$helper"
      fi
    done
  fi
else
  say "SKIPPED: restore Termux login environment before testing Git."
fi

say ""
say "=== Android and mount information ==="
if [[ -x "$TOYBOX" ]]; then
  say "Kernel: $(android "$TOYBOX" uname -m 2>/dev/null || printf unknown)"
  while IFS= read -r mount_line; do
    case "$mount_line" in *" /data "*) say "$mount_line" ;; esac
  done < /proc/mounts
fi

say ""
say "=== Alpine rootfs inspection (Android Toybox; no PRoot execution) ==="
for path in "$ROOT" "$ROOT/bin" "$ROOT/bin/sh" "$ROOT/bin/busybox" \
            "$ROOT/sbin/apk" "$ROOT/etc/apk/arch" "$ROOT/etc/apk/repositories" \
            "$ROOT/lib/apk/db" "$ROOT/var/cache/apk" "$ROOT/usr/share/zoneinfo"; do
  if [[ -e "$path" || -L "$path" ]]; then android_stat "$path"
  else say "MISSING: $path"; fi
done
if [[ -f "$ROOT/etc/apk/arch" ]]; then
  say "Alpine APK architecture file:"
  android "$TOYBOX" cat "$ROOT/etc/apk/arch" 2>&1
fi
say "Storage:"
if [[ -x "$TOYBOX" ]]; then android "$TOYBOX" df -h "$HOME" 2>&1; fi

say ""
say "=== Network test (Termux curl, only with preload present) ==="
if [[ -n "$LD_VALUE" && -x "$PREFIX_DIR/bin/curl" ]]; then
  "$PREFIX_DIR/bin/curl" -IL --connect-timeout 10 --max-time 20 \
    https://dl-cdn.alpinelinux.org/alpine/v3.25/releases/armv7/alpine-minirootfs-3.25.1-armv7.tar.gz 2>&1
  say "CURL_EXIT=$?"
else
  say "SKIPPED: restore the Termux login environment first."
fi

say ""
say "=== PRoot policy ==="
say "This diagnostic intentionally does not start PRoot or unset LD_PRELOAD."
say "The installed Termux app version/targetSdk must be identified first."
say "=== End diagnostic ==="
exit 0
\n'*}"
        say "EXECUTION PASS: $name"
        say "$first_line"
      else
        rc=$?
        say "EXECUTION FAIL: $name exit=$rc"
        say "$output"
      fi
    else
      say "MISSING/NOT EXECUTABLE: $binary"
    fi
  done
  say "Termux architecture:"
  "$PREFIX_DIR/bin/dpkg" --print-architecture 2>&1 || true
else
  say "SKIPPED: LD_PRELOAD is absent; do not interpret access failures in this state."
fi

say ""
say "=== Git fetch helper ==="
if [[ -n "$LD_VALUE" && -x "$PREFIX_DIR/bin/git" ]]; then
  GIT_EXEC_PATH="$("$PREFIX_DIR/bin/git" --exec-path 2>/dev/null || true)"
  say "GIT_EXEC_PATH=${GIT_EXEC_PATH:-<unavailable>}"
  if [[ -n "$GIT_EXEC_PATH" ]]; then
    for helper in git-fetch git-remote-https git-remote-http; do
      android_stat "$GIT_EXEC_PATH/$helper"
      if [[ -x "$GIT_EXEC_PATH/$helper" ]]; then
        say "HELPER_EXECUTABLE=$GIT_EXEC_PATH/$helper"
      else
        say "HELPER_NOT_EXECUTABLE=$GIT_EXEC_PATH/$helper"
      fi
    done
  fi
else
  say "SKIPPED: restore Termux login environment before testing Git."
fi

say ""
say "=== Android and mount information ==="
if [[ -x "$TOYBOX" ]]; then
  say "Kernel: $(android "$TOYBOX" uname -m 2>/dev/null || printf unknown)"
  while IFS= read -r mount_line; do
    case "$mount_line" in *" /data "*) say "$mount_line" ;; esac
  done < /proc/mounts
fi

say ""
say "=== Alpine rootfs inspection (Android Toybox; no PRoot execution) ==="
for path in "$ROOT" "$ROOT/bin" "$ROOT/bin/sh" "$ROOT/bin/busybox" \
            "$ROOT/sbin/apk" "$ROOT/etc/apk/arch" "$ROOT/etc/apk/repositories" \
            "$ROOT/lib/apk/db" "$ROOT/var/cache/apk" "$ROOT/usr/share/zoneinfo"; do
  if [[ -e "$path" || -L "$path" ]]; then android_stat "$path"
  else say "MISSING: $path"; fi
done
if [[ -f "$ROOT/etc/apk/arch" ]]; then
  say "Alpine APK architecture file:"
  android "$TOYBOX" cat "$ROOT/etc/apk/arch" 2>&1
fi
say "Storage:"
if [[ -x "$TOYBOX" ]]; then android "$TOYBOX" df -h "$HOME" 2>&1; fi

say ""
say "=== Network test (Termux curl, only with preload present) ==="
if [[ -n "$LD_VALUE" && -x "$PREFIX_DIR/bin/curl" ]]; then
  "$PREFIX_DIR/bin/curl" -IL --connect-timeout 10 --max-time 20 \
    https://dl-cdn.alpinelinux.org/alpine/v3.25/releases/armv7/alpine-minirootfs-3.25.1-armv7.tar.gz 2>&1
  say "CURL_EXIT=$?"
else
  say "SKIPPED: restore the Termux login environment first."
fi

say ""
say "=== PRoot policy ==="
say "This diagnostic intentionally does not start PRoot or unset LD_PRELOAD."
say "The installed Termux app version/targetSdk must be identified first."
say "=== End diagnostic ==="
exit 0
