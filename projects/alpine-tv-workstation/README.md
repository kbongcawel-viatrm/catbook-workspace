# Alpine TV Workstation — Xiaomi Mi TV Stick 4K (soul)

A cautious project to turn the Xiaomi Mi TV Stick 4K into a lightweight workstation for browsing, email, file editing, and terminal use.

> **Status:** Planning / discovery. No commands in this repository have been run on the TV. The supported first target is an Alpine Linux **AArch64 userspace** hosted by Android (preferably a proot environment), with persistent storage and remote SSH access. Native boot replacement is experimental and out of scope until device-specific boot support is proven.

## Target

| Property | Value |
|---|---|
| Product | Xiaomi TV Stick 4K (2022) |
| Model / codename | MiTV-AYFR0 / soul |
| SoC | Amlogic S905Y4 (Amlogic S4 family) |
| CPU / GPU | ARM Cortex-A35 / Mali-G31 MP2 |
| RAM / storage | 2 GB / 8 GB eMMC |
| Android | Android TV 11; 32-bit userspace reported by independent review |
| ADB endpoint | 192.168.2.239:5555 (operator-provided; not verified) |
| Goal | Browser, email, file editing, terminal |
| Persistence | Rootfs, home, packages, SSH host keys and configuration |

## Feasibility boundary

Alpine publishes AArch64 installation media and a Mini root filesystem. The ISO is boot media for compatible firmware; it is **not** an Android APK. The Mini root filesystem is designed for containers and minimal chroots and is the preferred artifact for the initial Android-hosted approach.

This TV Stick is not a generic UEFI PC or Raspberry Pi. Its Android firmware uses an Amlogic-specific boot chain and Android Verified Boot / A-B partitions. A generic Alpine ISO, generic U-Boot archive, or random device tree must never be flashed to internal eMMC.

The first milestone is a **persistent Alpine AArch64 userspace**, not replacement of Android. It can provide Linux CLI tools and remote SSH. A native Linux desktop, GPU acceleration, Wi-Fi drivers, and direct Linux boot are not assumed. Browser and email can initially remain Android apps.

## Architecture

1. Android remains the host OS. ADB is used for inspection and file transfer.
2. Alpine AArch64 Mini rootfs is unpacked into a dedicated persistent directory using a compatible Android terminal/runtime such as Termux + proot.
3. Rootfs and home use persistent storage. Prefer USB OTG only if reliably mounted and powered.
4. OpenSSH provides LAN-only access using public-key authentication.
5. Workstation packages are installed selectively. With 2 GB RAM and 8 GB internal storage, avoid a heavyweight desktop by default.
6. Validation checks architecture, package manager, SSH from another LAN host, persistence after reboot, and backup/restore.

## Project layout

- AGENTS.md — operating rules for Codex, Cline, Devin and other agents.
- docs/DEVICE-RESEARCH.md — hardware and boot constraints.
- docs/IMPLEMENTATION-PLAN.md — phased implementation and acceptance criteria.
- scripts/preflight-adb.sh — read-only device inventory.
- scripts/bootstrap-alpine-proot.sh — guarded rootfs extraction; no boot changes.
- scripts/validate.sh — local Alpine validation.
- scripts/backup.sh — rootfs backup archive and SHA256.
- config/ssh-hardening.example.conf — example SSH settings.

## Quick start

From an authorized host with Android platform-tools:

```sh
adb connect 192.168.2.239:5555
adb devices -l
bash scripts/preflight-adb.sh
```

The IP may change after DHCP renewal. Set ADB_SERIAL to override it.

## Security

- Never commit passwords, SSH private keys, firmware dumps, partition dumps, or device-unique secrets.
- Keep ADB and SSH LAN-only. Use a VPN for remote access; do not port-forward SSH publicly.
- Require explicit operator confirmation before changing Android settings, bootloader, partitions, or stored data.
- Back up before changes and test restore before relying on it.
- Do not assume ADB TCP remains enabled or Android permits background services while sleeping.

## References

- Alpine downloads: https://alpinelinux.org/downloads/
- Alpine media selection: https://docs.alpinelinux.org/user-handbook/0.1a/Installing/medium.html
- Alpine setup-alpine: https://docs.alpinelinux.org/user-handbook/0.1a/Installing/setup_alpine.html
- Alpine apk: https://docs.alpinelinux.org/user-handbook/0.1a/Working/apk.html
- Alpine post-install: https://docs.alpinelinux.org/user-handbook/0.1a/Working/post-install.html
- AYFR0 firmware research: https://github.com/RodrigoDeveloperX/xiaomi-mi-tv-stick-4k-mdz-27-aa-recovery
- CoreELEC AYFR0 discussion: https://discourse.coreelec.org/t/xiaomi-4k-tv-stick-ayfr0/59855

## Current result

This is a plan and guarded scripts only. The TV has not been inventoried, Alpine has not been installed, SSH has not been validated, and no backup has been created.
