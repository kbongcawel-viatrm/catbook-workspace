# Agent instructions

Target: Xiaomi Mi TV Stick 4K, MiTV-AYFR0, codename soul, Amlogic S905Y4.

## Mandatory constraints

- Read README.md and docs/DEVICE-RESEARCH.md before making changes.
- Prefer Android-hosted Alpine userspace (proot or an equally reversible mechanism). Do not treat the AArch64 ISO as an APK.
- Never flash or write boot, recovery, vbmeta, dtbo, super, vendor, system, or other Android partitions.
- Never unlock/relock the bootloader, disable verified boot, factory reset, wipe storage, or change firmware without explicit written approval.
- The ADB endpoint is operator-provided; do not assume a cloud coding environment can reach a private LAN IP.
- Modifying scripts must require an explicit --apply flag. Inspection scripts remain read-only.
- Use strict shell error handling, quote variables, validate prerequisites and avoid destructive defaults.
- Do not commit passwords, keys, firmware images, partition dumps, or device-unique identifiers.
- SSH must be LAN-only and key-authenticated. Do not propose public port forwarding.
- Design for 2 GB RAM and 8 GB eMMC. Avoid full KDE/GNOME unless measured feasibility supports it.
- Test shell syntax with bash -n and unit-test guards without a connected device.
- Never report installation, validation, remote access, or backup success without command output proving it.

## Milestones

1. Read-only ADB inventory and ABI confirmation.
2. Determine whether Android userspace supports 64-bit binaries.
3. Prepare a dedicated persistent directory; investigate USB storage only if available.
4. Download official Alpine Mini rootfs for AArch64 and verify published SHA256.
5. Run without altering Android partitions.
6. Install minimal OpenSSH, tmux, editor, certificates, git and file utilities.
7. Create non-root user and configure SSH public-key authentication.
8. Validate local shell and SSH from a second LAN host.
9. Verify persistence after Android reboot.
10. Back up off-device and test restore into a separate rootfs.
11. Consider native boot only after a verified stock recovery path and device-specific kernel/device-tree support exist.

## Applications

Start with terminal (ash/bash, tmux), editor (vim or micro), file operations (SFTP/SCP/rsync), and Android browser/email apps. Investigate a Linux GUI only after confirming display, GPU and memory feasibility.

## Device access

Never claim to have connected to the private LAN endpoint unless a real execution tool did so. Otherwise provide commands for the operator and analyze returned output.
