#!/data/data/com.termux/files/usr/bin/bash
# Xiaomi Mi TV Stick 4K (AYFR0 / soul) - Termux ADB toolkit
# Safe defaults: audit + backup only; disable is opt-in; never uninstall packages.
set -Eeuo pipefail
IFS=$'\n\t'

readonly DEFAULT_TV_IP="192.168.2.239"
readonly DEVICE_NAME="Xiaomi Mi TV Stick 4K (AYFR0 / soul)"
readonly WALLPAPER_PAGE="https://moewalls.com/anime/lynae-peppermint-wuthering-waves-live-wallpaper/"
readonly ROOT_DIR="${HOME}/ayfr0-toolkit"
readonly BACKUP_DIR="${ROOT_DIR}/backup"
readonly LOG_FILE="${ROOT_DIR}/ayfr0.log"
readonly TV_IP="${TV_IP:-$DEFAULT_TV_IP}"
readonly ADB_PORT="${ADB_PORT:-5555}"
readonly SERIAL="${TV_IP}:${ADB_PORT}"

mkdir -p "$BACKUP_DIR"
touch "$LOG_FILE"

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*" | tee -a "$LOG_FILE"; }
die() { log "ERROR: $*"; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

install_deps() {
  have pkg || die "Run this inside Termux; pkg was not found."
  if ! have adb; then
    log "Installing Android platform-tools..."
    pkg update -y
    pkg install -y android-tools
  fi
  have curl || pkg install -y curl
  have sha256sum || pkg install -y coreutils
}

adb_cmd() { adb -s "$SERIAL" "$@"; }
tv_shell() { adb_cmd shell "$@"; }

connect_tv() {
  install_deps
  log "Connecting to $DEVICE_NAME at $SERIAL"
  adb connect "$SERIAL" | tee -a "$LOG_FILE"
  local state
  state="$(adb_cmd get-state 2>/dev/null | tr -d '\r' || true)"
  [[ "$state" == "device" ]] || die "ADB not authorized/reachable. Enable ADB debugging, accept the RSA prompt, and confirm the TV's ADB port."
}

check_model() {
  local model product device fingerprint sdk release
  model="$(tv_shell getprop ro.product.model | tr -d '\r')"
  product="$(tv_shell getprop ro.product.name | tr -d '\r')"
  device="$(tv_shell getprop ro.product.device | tr -d '\r')"
  fingerprint="$(tv_shell getprop ro.build.fingerprint | tr -d '\r')"
  sdk="$(tv_shell getprop ro.build.version.sdk | tr -d '\r')"
  release="$(tv_shell getprop ro.build.version.release | tr -d '\r')"

  {
    echo "timestamp=$(date -Is)"
    echo "expected_device=$DEVICE_NAME"
    echo "ip=$SERIAL"
    echo "model=$model"
    echo "product=$product"
    echo "device=$device"
    echo "android_release=$release"
    echo "sdk=$sdk"
    echo "fingerprint=$fingerprint"
  } | tee "$BACKUP_DIR/device-info.txt" | tee -a "$LOG_FILE"

  [[ "$sdk" == "30" ]] || log "WARNING: SDK is '$sdk'; Android 11 normally reports SDK 30."
  if [[ "$device$product$model" != *soul* && "$device$product$model" != *AYFR0* ]]; then
    log "WARNING: Firmware identifiers do not explicitly contain soul/AYFR0."
    return 2
  fi
  return 0
}

backup_state() {
  log "Backing up package and settings state..."
  tv_shell pm list packages -3 | tr -d '\r' | sort > "$BACKUP_DIR/third-party-packages.txt"
  tv_shell pm list packages -e | tr -d '\r' | sed 's/^package://' | sort > "$BACKUP_DIR/enabled-packages.txt"
  tv_shell pm list packages -d | tr -d '\r' | sed 's/^package://' | sort > "$BACKUP_DIR/disabled-packages.txt"
  tv_shell pm list packages | tr -d '\r' | sed 's/^package://' | sort > "$BACKUP_DIR/all-packages.txt"
  tv_shell settings list global | tr -d '\r' > "$BACKUP_DIR/settings-global.txt"
  tv_shell settings list secure | tr -d '\r' > "$BACKUP_DIR/settings-secure.txt"
  tv_shell settings list system | tr -d '\r' > "$BACKUP_DIR/settings-system.txt"
  tv_shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null |
    tr -d '\r' > "$BACKUP_DIR/home-activity.txt" || true
  tv_shell dumpsys meminfo | tr -d '\r' > "$BACKUP_DIR/meminfo-before.txt"
  log "Backup stored in $BACKUP_DIR"
}

# Deliberately limited generic candidates. Do not use the older aquaman package
# list on AYFR0 without device-specific verification.
readonly CANDIDATES=(
  "com.google.android.feedback"
  "com.google.android.tv.bugreportsender"
  "com.android.printspooler"
)

show_candidates() {
  log "Candidate packages:"
  local p
  for p in "${CANDIDATES[@]}"; do
    if grep -Fxq "$p" "$BACKUP_DIR/all-packages.txt"; then
      printf '  [FOUND]   %s\n' "$p"
    else
      printf '  [MISSING] %s\n' "$p"
    fi
  done
}

audit() {
  connect_tv
  check_model || log "Identity warning recorded; audit only."
  backup_state
  show_candidates
  log "Audit complete; no device settings or packages changed."
}

debloat() {
  connect_tv
  check_model || die "Device identity did not match AYFR0/soul. Refusing package changes."
  backup_state
  show_candidates
  printf '\nOnly present packages above will be disabled; no packages are uninstalled.\n'
  read -r -p "Type DISABLE to continue: " answer
  [[ "$answer" == "DISABLE" ]] || { log "Cancelled."; return 0; }

  local p
  : > "$BACKUP_DIR/disabled-by-this-script.txt"
  for p in "${CANDIDATES[@]}"; do
    if grep -Fxq "$p" "$BACKUP_DIR/all-packages.txt"; then
      log "Disabling $p"
      if tv_shell pm disable-user --user 0 "$p" 2>&1 | tee -a "$LOG_FILE"; then
        printf '%s\n' "$p" >> "$BACKUP_DIR/disabled-by-this-script.txt"
      else
        log "WARNING: could not disable $p"
      fi
    fi
  done
  tv_shell input keyevent KEYCODE_HOME || true
  log "Debloat pass complete. Run 'bash exe.sh restore' to reverse recorded changes."
}

restore() {
  connect_tv
  local state_file="$BACKUP_DIR/disabled-by-this-script.txt"
  [[ -s "$state_file" ]] || die "No recorded disabled packages found."
  local p
  while IFS= read -r p; do
    [[ -n "$p" ]] || continue
    log "Re-enabling $p"
    tv_shell pm enable --user 0 "$p" 2>&1 | tee -a "$LOG_FILE" || true
  done < "$state_file"
  : > "$state_file"
  tv_shell input keyevent KEYCODE_HOME || true
  log "Restore complete."
}

wallpaper_instructions() {
  cat <<EOF
Wallpaper page:
$WALLPAPER_PAGE

The inspected MoeWalls page describes a Windows/Mac desktop live wallpaper and
does not expose a direct MP4 download URL in its page content. Android TV has no
universal built-in video wallpaper setter. A video wallpaper requires a TV-
compatible Android app implementing WallpaperService.

Recommended:
1. Open the page in a browser and use its official Download Wallpaper button.
2. Confirm the downloaded asset is a video file and review the site's terms.
3. Copy it to the TV, e.g. with a file manager or from an ADB host:
   adb push ./lynae-video.mp4 /sdcard/Movies/
4. Install a reputable Android TV-compatible video live-wallpaper app.
5. Use that app to choose the local video and apply it. If no TV app is suitable,
   use a compatible screensaver app instead.

This action does not alter launcher, DRM, Google Cast, Bluetooth, Wi-Fi,
Play Services, TV setup, or OTA update components.
EOF
}

main() {
  case "${1:-audit}" in
    audit) audit ;;
    debloat) debloat ;;
    restore) restore ;;
    wallpaper) wallpaper_instructions ;;
    help|-h|--help)
      printf 'Usage: bash exe.sh [audit|debloat|restore|wallpaper|help]\n'
      ;;
    *) die "Unknown action: $1" ;;
  esac
}
main "$@"
