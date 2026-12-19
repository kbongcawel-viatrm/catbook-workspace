#!/usr/bin/env bash
# Xiaomi Mi TV Stick 4K (AYFR0 / soul) - Ubuntu ADB host toolkit.
# Run on Ubuntu (including an Ubuntu userspace on the Vivo Y11), NOT on the TV.
set -Eeuo pipefail

ADB_HOST="${ADB_HOST:-192.168.2.239}"
ADB_PORT="${ADB_PORT:-5555}"
SERIAL="${ADB_SERIAL:-${ADB_HOST}:${ADB_PORT}}"
BASE_DIR="${HOME}/ayfr0-ubuntu-toolkit"
BACKUP_DIR="${BASE_DIR}/backup"
DISABLED_FILE="${BASE_DIR}/disabled-by-this-script.txt"
LOG_FILE="${BASE_DIR}/toolkit.log"

# Conservative list only. These are optional feedback/printing components.
# Review the audit first; package availability varies by firmware.
CANDIDATES=(
  "com.google.android.feedback"
  "com.google.android.tv.bugreportsender"
  "com.android.printspooler"
)

usage() {
  cat <<'EOF'
Usage: ./ubuntu.sh [audit|status|debloat|restore|help]

Commands:
  audit    Connect, verify the TV identity, and save a diagnostic snapshot (default).
  status   Show ADB connection and target identity.
  debloat  Disable only the conservative optional package list (reversible).
  restore  Re-enable packages disabled by this script.

Environment overrides:
  ADB_HOST=192.168.2.239
  ADB_PORT=5555
  ADB_SERIAL=192.168.2.239:5555

Run this script on Ubuntu. The Xiaomi TV Stick is the ADB target.
EOF
}

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*" | tee -a "$LOG_FILE"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

mkdir -p "$BACKUP_DIR"
touch "$LOG_FILE"

install_adb_if_needed() {
  command -v adb >/dev/null 2>&1 && return 0
  command -v apt-get >/dev/null 2>&1 || die "adb is missing and apt-get is unavailable. Install Android platform-tools."
  log "adb not found; attempting to install android-tools-adb."
  if [[ "$(id -u)" -eq 0 ]]; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y android-tools-adb
  elif command -v sudo >/dev/null 2>&1; then
    sudo apt-get update
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y android-tools-adb
  else
    die "Install adb first: apt update && apt install -y android-tools-adb"
  fi
  command -v adb >/dev/null 2>&1 || die "adb installation did not provide the adb command."
}

adb_target() { adb -s "$SERIAL" "$@"; }

connect_target() {
  install_adb_if_needed
  adb start-server >/dev/null
  log "Connecting to $SERIAL"
  adb connect "$SERIAL" 2>&1 | tee -a "$LOG_FILE" || true
  local state
  state="$(adb devices | awk -v s="$SERIAL" '$1 == s {print $2; exit}')"
  [[ "$state" == "device" ]] || die "Target is not authorized/online (ADB state: ${state:-not listed}). Enable network ADB and approve the host on the TV."
}

get_prop() { adb_target shell getprop "$1" 2>/dev/null | tr -d '\r'; }

check_model() {
  local model product device fingerprint identity
  model="$(get_prop ro.product.model)"
  product="$(get_prop ro.product.name)"
  device="$(get_prop ro.product.device)"
  fingerprint="$(get_prop ro.build.fingerprint)"
  identity="${model} ${product} ${device} ${fingerprint}"
  printf 'Model:       %s\nProduct:     %s\nDevice:      %s\nFingerprint: %s\n' "$model" "$product" "$device" "$fingerprint"
  if ! printf '%s' "$identity" | grep -Eiq 'AYFR0|soul'; then
    die "Target identity does not contain AYFR0 or soul. Refusing debloat. Confirm this is the intended TV Stick."
  fi
}

audit() {
  connect_target
  log "Verifying Xiaomi AYFR0 / soul identity."
  check_model
  local stamp out
  stamp="$(date '+%Y%m%d-%H%M%S')"
  out="$BACKUP_DIR/audit-$stamp"
  mkdir -p "$out"
  log "Saving diagnostic snapshot to $out"
  {
    echo "Host timestamp: $(date -Is)"
    echo "ADB serial: $SERIAL"
    echo "Model: $(get_prop ro.product.model)"
    echo "Product: $(get_prop ro.product.name)"
    echo "Device: $(get_prop ro.product.device)"
    echo "Android release: $(get_prop ro.build.version.release)"
    echo "SDK: $(get_prop ro.build.version.sdk)"
    echo "Fingerprint: $(get_prop ro.build.fingerprint)"
  } > "$out/device-properties.txt"
  adb_target shell pm list packages -3 > "$out/third-party-packages.txt"
  adb_target shell pm list packages -e > "$out/enabled-packages.txt"
  adb_target shell pm list packages -d > "$out/disabled-packages.txt"
  adb_target shell pm list packages > "$out/all-packages.txt"
  adb_target shell settings list global > "$out/settings-global.txt"
  adb_target shell settings list secure > "$out/settings-secure.txt"
  adb_target shell settings list system > "$out/settings-system.txt"
  adb_target shell dumpsys activity activities > "$out/activity-activities.txt"
  adb_target shell dumpsys meminfo > "$out/meminfo.txt"
  log "Audit complete: $out"
}

status() {
  connect_target
  check_model
  printf '\nADB device state:\n'
  adb devices -l | awk -v s="$SERIAL" 'NR == 1 || $1 == s'
}

debloat() {
  connect_target
  check_model
  echo
  echo "The following optional packages may be disabled (not uninstalled):"
  printf '  - %s\n' "${CANDIDATES[@]}"
  echo
  echo "This does not remove apps and can be reversed with: ./ubuntu.sh restore"
  read -r -p 'Type DISABLE to continue: ' confirmation
  [[ "$confirmation" == "DISABLE" ]] || die "Cancelled."
  touch "$DISABLED_FILE"
  local pkg result
  for pkg in "${CANDIDATES[@]}"; do
    if adb_target shell pm path "$pkg" 2>/dev/null | grep -q '^package:'; then
      if grep -Fxq "$pkg" "$DISABLED_FILE"; then
        log "Already tracked as disabled by this script: $pkg (skipping)"
        continue
      fi
      if ! adb_target shell pm list packages -e "$pkg" 2>/dev/null | grep -Fxq "package:$pkg"; then
        log "Not currently enabled; leaving unchanged: $pkg"
        continue
      fi
      result="$(adb_target shell pm disable-user --user 0 "$pkg" 2>&1 | tr -d '\r' || true)"
      printf '%s\n' "$result"
      if printf '%s' "$result" | grep -Eqi 'new state: disabled-user|already disabled'; then
        printf '%s\n' "$pkg" >> "$DISABLED_FILE"
        log "Disabled and recorded: $pkg"
      else
        log "No confirmed disable for $pkg; not adding it to restore list."
      fi
    else
      log "Package not present; skipping: $pkg"
    fi
  done
  log "Debloat pass finished. Restore list: $DISABLED_FILE"
}

restore() {
  connect_target
  check_model
  [[ -s "$DISABLED_FILE" ]] || { log "No packages recorded for restoration."; return 0; }
  local pkg result
  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] || continue
    result="$(adb_target shell pm enable --user 0 "$pkg" 2>&1 | tr -d '\r' || true)"
    printf '%s: %s\n' "$pkg" "$result"
  done < "$DISABLED_FILE"
  mv "$DISABLED_FILE" "$DISABLED_FILE.restored-$(date '+%Y%m%d-%H%M%S')"
  log "Restore pass finished."
}

case "${1:-audit}" in
  audit) audit ;;
  status) status ;;
  debloat) debloat ;;
  restore) restore ;;
  help|-h|--help) usage ;;
  *) usage >&2; exit 2 ;;
esac
