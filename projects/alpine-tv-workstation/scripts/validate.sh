#!/bin/sh
set -eu

fail() { echo "FAIL: $*" >&2; exit 1; }
command -v apk >/dev/null 2>&1 || fail "apk not found; are you inside Alpine?"
[ -r /etc/alpine-release ] || fail "/etc/alpine-release not found"
[ -d /etc/apk ] || fail "/etc/apk not found"

echo "== Alpine validation =="
printf "Release: "; cat /etc/alpine-release
printf "Architecture: "; apk --print-arch
printf "Kernel: "; uname -a
printf "Identity: "; id
printf '\nDisk usage:\n'; df -h 2>/dev/null || true
printf '\nAPK version:\n'; apk --version
printf '\nRepositories:\n'; sed -n '1,20p' /etc/apk/repositories

echo
echo "PASS: core Alpine userspace checks completed."
echo "This does not prove SSH reachability or reboot persistence."
