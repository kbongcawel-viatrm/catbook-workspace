# Xiaomi Mi TV Stick AYFR0 — Alpine Linux Desktop Runbook

**Target**
- Xiaomi Mi TV Stick, model `AYFR0`
- Reported codename: `soul`
- Current terminal: Termux
- Goal: minimal Alpine Linux userspace with a graphical desktop on the HDMI-connected TV

**Safety policy:** The supported first milestone is Alpine running inside Android through Termux/PRoot. Do not unlock the bootloader, flash partitions, write raw block devices, erase userdata, change boot slots, or replace Android. Native Alpine boot is a separate research project and requires device-specific evidence.

## 1. Architecture decision

### Alpine userspace hosted by Android — recommended

Termux runs Alpine through PRoot or `proot-distro`. Android retains its kernel, bootloader, drivers, and hardware ownership. Alpine supplies `apk` and Linux applications. The graphical display is forwarded through Termux:X11 or VNC.

Benefits:
- No Android root or bootloader unlock required.
- No Android partition changes.
- Reversible by removing the Alpine rootfs.
- Alpine packages use `apk`.

Limitations:
- This is not a native Linux installation or a VM.
- PRoot's guest root is simulated, not Android root.
- Android owns Wi-Fi, HDMI, USB, power management, and kernel drivers.
- No normal systemd/PID 1, kernel module loading, direct DRM/KMS, or general device passthrough.
- Rendering can be software-only; performance depends on Android build, memory, and thermal limits.

### Native Alpine boot — not approved yet

Native boot requires verified information about the exact SoC and board, boot chain, partition map, bootloader unlockability, firmware, kernel/device tree, Wi-Fi/remote/HDMI drivers, and recovery method. The codename `soul` and marketing model alone do not prove compatibility.

Do not flash generic Amlogic images or images built for another Xiaomi stick. Do not guess the SoC.

## 2. GitHub references

1. **Linux for Android Manager** — https://github.com/pdev-labs/Linux-For-Android
   - Termux + PRoot manager supporting Alpine and other distributions.
   - Desktop options include XFCE, LXDE, and MATE.
   - Display options include Termux:X11 and VNC.
   - FAQ documents PRoot limitations and warns it is not a security sandbox.
   - AYFR0 is not in its verified device matrix; use as an implementation reference, not proof of compatibility.

2. **Minimal Alpine + XFCE + VNC example** — https://github.com/xiongzu123456/ai-linux-desktop
   - Useful reference for extracting Alpine minirootfs and starting a VNC desktop.
   - Not an AYFR0-specific port. Inspect scripts before execution.

3. **Termux PRoot distro** — https://github.com/termux/proot-distro

4. **Termux:X11** — https://github.com/termux/termux-x11

## 3. Phase 0 — read-only device discovery

Run in Termux. This creates a local diagnostic report. It does not change Android system settings or partitions.

```bash
set -eu
REPORT="$HOME/ayfr0-discovery-$(date +%Y%m%d-%H%M%S).txt"

{
  echo "=== timestamp ==="
  date -Is 2>/dev/null || date
  echo "=== Android build ==="
  getprop ro.build.fingerprint
  getprop ro.build.version.release
  getprop ro.build.version.sdk
  echo "=== product identifiers ==="
  getprop ro.product.model
  getprop ro.product.device
  getprop ro.product.name
  getprop ro.product.board
  getprop ro.hardware
  getprop ro.boot.hardware
  getprop ro.soc.model
  getprop ro.bootloader
  echo "=== CPU ABI ==="
  getprop ro.product.cpu.abi
  getprop ro.product.cpu.abilist
  uname -a
  getprop ro.kernel.version
  echo "=== memory ==="
  grep -E 'MemTotal|MemAvailable|SwapTotal|SwapFree' /proc/meminfo
  echo "=== storage ==="
  df -h "$HOME" /data 2>/dev/null || true
  echo "=== Termux ==="
  printf 'PREFIX=%s\nHOME=%s\n' "$PREFIX" "$HOME"
  command -v termux-info >/dev/null 2>&1 && termux-info || true
  echo "=== filtered Android properties ==="
  getprop | grep -Ei 'soc|hardware|board|device|product|bootloader|build.fingerprint' || true
  echo "=== device tree model, if readable ==="
  cat /proc/device-tree/model 2>/dev/null || true
} 2>&1 | tee "$REPORT"

echo "Report saved: $REPORT"
```

Also try these read-only device-tree paths:

```bash
for f in /sys/firmware/devicetree/base/model \
         /sys/firmware/devicetree/base/compatible \
         /proc/device-tree/compatible; do
  if [ -r "$f" ]; then
    echo "=== $f ==="
    tr '\0' '\n' < "$f"
  fi
done
```

**Stop condition:** If these properties do not identify the SoC and board conclusively, do not guess. Preserve the report and research the exact AYFR0 firmware and board before native-boot work.

Do not publish serial numbers, Android IDs, Wi-Fi credentials, MAC addresses, tokens, or other personal identifiers.

## 4. Phase 1 — check Termux prerequisites

Use a current Termux build from F-Droid or official Termux GitHub releases. Do not mix Termux and plugin APKs installed from incompatible signing sources.

```bash
pkg update
pkg upgrade
pkg install -y bash coreutils curl wget git tar proot proot-distro file
```

Check architecture and resources:

```bash
uname -m
getprop ro.product.cpu.abi
df -h "$HOME"
grep -E 'MemTotal|MemAvailable' /proc/meminfo
proot --version
proot-distro list
```

Architecture:
- `aarch64` / Android ABI `arm64-v8a`: Alpine `aarch64`.
- `armv7l` / ABI `armeabi-v7a`: Alpine `armv7`.
- Never install an x86_64 rootfs on ARM.
- Only use a 64-bit guest when the host ABI is actually 64-bit.

## 5. Phase 2 — install Alpine through proot-distro

Check that Alpine is listed:

```bash
proot-distro list
```

If listed:

```bash
proot-distro install alpine
proot-distro login alpine
```

Inside Alpine:

```sh
cat /etc/alpine-release
apk update
apk upgrade
apk add --no-cache bash ca-certificates curl wget git nano htop procps
```

Exit:

```sh
exit
```

If Alpine is not listed, do not improvise by piping a remote installer directly to a shell. Inspect the current Termux PRoot distro documentation and use its documented Alpine import procedure.

## 6. Phase 3 — graphical interface

### Preferred first option: Termux:X11

Termux:X11 requires Android 8/API 26 or later per its project documentation. Install the Android companion APK from the official project release and install its matching Termux package.

In Termux:

```bash
pkg install -y x11-repo
pkg install -y termux-x11-nightly
```

The Android companion app and Termux package must be compatible versions. Follow the official Termux:X11 README for launch order and permissions.

Inside Alpine, inspect available package names before installing a desktop:

```sh
apk search xfce
apk search xorg-server
```

Start with only the required X11/display components, XFCE session/panel components, a terminal, D-Bus session support, and fonts. Avoid large desktop metapackages that add unrelated applications. Package names can vary by Alpine branch; verify them using `apk search`.

### Alternative: VNC

Use VNC if Termux:X11 is unavailable or unstable. Bind the VNC listener to localhost only, set a password, and never expose port 5901 to the LAN or Internet.

Check available package names inside Alpine:

```sh
apk search tigervnc
apk search x11vnc
apk search xfce
```

Do not copy a VNC startup script from a third-party project without reviewing it. Confirm it binds to `127.0.0.1`, not `0.0.0.0`.

## 7. Phase 4 — tune for TV-stick constraints

The AYFR0 RAM, CPU, GPU, and thermal limits must be measured, not assumed. Start with CLI Alpine and add only what is necessary.

Minimal baseline:
- Alpine base
- BusyBox/ash (default)
- `ca-certificates`
- `curl` or `wget`
- `git`, only if required
- One X11 display backend
- One lightweight window manager or XFCE components
- One terminal emulator
- A small font set

Avoid initially:
- GNOME or KDE
- Full office suites
- Multiple display servers
- Docker/Podman inside PRoot
- systemd
- Unneeded background services
- GPU tweaks before graphics capabilities are identified

Use Android's battery/app settings to prevent Termux from being killed in the background. Do not disable Android security controls or apply undocumented ADB settings as a first-line fix.

## 8. Phase 5 — validation

Inside Alpine:

```sh
cat /etc/alpine-release
uname -m
df -h
free -h 2>/dev/null || cat /proc/meminfo
apk info
```

In Termux:

```bash
ps -A | grep -Ei 'proot|xfce|Xvnc|x11vnc|termux-x11' || true
ss -lnt 2>/dev/null | grep -E '5901|6001' || true
```

Acceptance criteria:
- Android TV remains bootable and intact.
- Alpine can be entered and exited reliably.
- APK update and package installation succeed.
- GUI appears on the TV display.
- GUI can close without killing Android/Termux.
- VNC, if used, listens on loopback and is password-protected.
- Memory use and thermal behaviour are acceptable during a 30-minute session.
- No Android partition or boot configuration was modified.

## 9. Native Alpine feasibility — read-only research only

Do not begin native installation until all are confirmed with public, device-specific evidence:

1. Exact SoC and board identifier from Phase 0.
2. Exact AYFR0 firmware build and Android version.
3. Bootloader unlock procedure and official unlock status.
4. Verified Boot/AVB state and rollback constraints.
5. Partition map, boot image format, DTB location, and recovery method.
6. Maintained Linux kernel/device-tree port for this exact board or a demonstrably identical board.
7. Working HDMI, USB, Wi-Fi, Bluetooth, IR remote, and audio support.
8. Recoverable stock firmware image for the exact hardware revision.

A generic Alpine ARM rootfs is not a bootable board image. Alpine userspace does not supply the board-specific kernel, bootloader, DTB, firmware, or drivers.

**Never run** `dd`, `fastboot flash`, `fastboot erase`, `flash_erase`, `mtd write`, `reboot bootloader`, or bootloader-unlock commands as part of Termux userspace setup.

## 10. Rollback

For the PRoot installation, exit Alpine and remove only the Alpine distribution:

```bash
proot-distro list
proot-distro remove alpine
```

Use the exact distribution name shown by `proot-distro list`. This removes the Linux userspace only and does not modify Android firmware or partitions.

Remove the Termux:X11 companion app separately through Android settings if no longer needed.

## 11. Instructions for ChatGPT during device execution

The user has already supplied model AYFR0, codename `soul`, and terminal Termux. Do not ask for these again.

Use the Phase 0 report and request only missing output. Do not ask the user to unlock or flash anything. After the report:

1. Confirm Android ABI and SoC.
2. Confirm free storage and RAM.
3. Select Alpine architecture.
4. Select Termux:X11 or VNC based on Android API and availability.
5. Select CLI-only, minimal window manager, or XFCE based on resources.
6. Generate commands specific to the observed environment.
7. Execute one reversible phase at a time and validate its output before continuing.

**Success target:** a lightweight Alpine desktop hosted by Android on AYFR0, installed and managed through Termux, with stock Android firmware preserved.
