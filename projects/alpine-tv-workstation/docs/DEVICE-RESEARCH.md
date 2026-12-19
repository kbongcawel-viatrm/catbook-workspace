# Device research: Xiaomi Mi TV Stick 4K (AYFR0 / soul)

## Reported identity and hardware

| Field | Value |
|---|---|
| Product | Xiaomi TV Stick 4K (2022) |
| Model | MiTV-AYFR0 |
| Codename | soul |
| Platform | Amlogic S4 |
| SoC | Amlogic S905Y4 |
| CPU / GPU | Quad-core ARM Cortex-A35 / Mali-G31 MP2 |
| RAM / storage | 2 GB / 8 GB eMMC |
| Android | Android TV 11; a third-party review reports a 32-bit Android userspace |
| Target ADB | 192.168.2.239:5555 (provided by operator; not independently verified) |

The CPU's 64-bit capability does not prove that Android exposes a 64-bit userspace or that Linux boot is supported.

## Evidence and implications

- Alpine downloads publishes AArch64 Standard and Mini root filesystem artifacts. Mini is intended for containers and minimal chroots: https://alpinelinux.org/downloads/
- Alpine's installation media handbook explains architecture and image selection: https://docs.alpinelinux.org/user-handbook/0.1a/Installing/medium.html
- setup-alpine is intended for a booted Alpine environment; it does not provide Android firmware integration for this Xiaomi device: https://docs.alpinelinux.org/user-handbook/0.1a/Installing/setup_alpine.html
- Firmware analysis for AYFR0 identifies device soul, model MiTV-AYFR0, platform s4, Android boot/vendor_boot/dtbo/vbmeta and A/B partitions: https://github.com/RodrigoDeveloperX/xiaomi-mi-tv-stick-4k-mdz-27-aa-recovery/blob/main/docs/firmware-contents.md
- A device review reports Android TV 11 32-bit, S905Y4 and no standard IMG firmware installation route: https://androidpctv.com/xiaomi-tv-stick-4k-review/
- A CoreELEC discussion documents unsuccessful or unstable generic S905Y4 device-tree boot attempts for AYFR0: https://discourse.coreelec.org/t/xiaomi-4k-tv-stick-ayfr0/59855

## Userspace versus native operating system

**Alpine userspace** runs Alpine packages and filesystem on top of Android's existing kernel, typically via proot. It can provide CLI tools and remote services but does not replace Android and does not automatically provide a native Linux desktop, accelerated graphics, or Linux drivers.

**Native Alpine OS** requires compatible kernel, device tree, bootloader handoff, display/audio/Wi-Fi/Bluetooth drivers, storage layout, and a tested boot/recovery strategy. A generic ISO or generic U-Boot package is not device-specific.

## Native boot go/no-go requirements

Do not proceed until the actual bootloader state is verified, complete matching stock firmware and a tested recovery path are available, partition map and A/B slot state have been captured, exact kernel/device tree support is established, hardware functions are demonstrated, and the operator explicitly approves the risk. Locked bootloader, Android Verified Boot, or unavailable recovery images are hard stop conditions.

## Storage

8 GB eMMC is limited and Android already consumes much of it. Inspect free space before download/extraction. Prefer USB OTG only if the device can mount it consistently and the adapter provides adequate power. Separate rootfs, home and backups.

## Remote access

Use an unprivileged account and SSH public keys. Restrict SSH to the LAN. For away-from-home access use a VPN under the operator's control; do not expose SSH directly to the internet.
