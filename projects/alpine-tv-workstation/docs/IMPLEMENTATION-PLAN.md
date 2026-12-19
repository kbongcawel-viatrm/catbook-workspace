# Implementation plan

## Phase 0 — read-only inventory

Run from an authorized host with Android platform-tools:

```sh
adb connect 192.168.2.239:5555
adb devices -l
bash scripts/preflight-adb.sh
```

Capture device properties, Android version, CPU ABI/ABI list, kernel architecture, free storage, mounts, identity, root availability, network interfaces, and installed terminal runtime.

**Gate:** If Android userspace only supports 32-bit processes, do not try to execute an AArch64 rootfs directly through proot. Investigate a compatible armv7 userspace or alternate execution mechanism. Do not infer runtime ABI from CPU alone.

## Phase 1 — runtime

Operator installs or uses a maintained Android terminal/runtime capable of proot. Confirm ABI, storage permissions, background behavior and process limits. This repository does not silently install APKs.

Create a persistent destination outside app cache. USB storage is optional and must be tested for reliable mounting.

## Phase 2 — Alpine artifact

Select current stable AArch64 Mini root filesystem from https://alpinelinux.org/downloads/. Record exact release and URL. Download matching published SHA256 and verify before extraction. Do not use Alpine edge or x86_64 as an implicit fallback. Do not use the Standard ISO for Android userspace.

## Phase 3 — bootstrap

Review the guarded script, set exact official URL and checksum, then run with --apply. It refuses to overwrite an existing destination and never accesses Android boot partitions.

Inside Alpine, configure stable apk repositories, install a small package set, create a non-root user, and configure OpenSSH public-key authentication.

## Phase 4 — workstation tools

Suggested small base: openssh, tmux, vim or micro, curl, wget, git, ca-certificates, file, less, htop, rsync. Start with Android browser and email apps. Do not install KDE/GNOME or multiple browsers by default on 2 GB RAM.

## Phase 5 — remote validation

From a second LAN host, connect to the TV's current address and SSH port. Authenticate as a non-root user using a key. Verify uname -m, /etc/alpine-release, apk info and df -h. Test SFTP upload/download and permissions. ICMP ping is optional.

Only report remote access as validated after a second device successfully authenticates.

## Phase 6 — persistence and backup

Persist rootfs and home in a stable directory. Confirm runtime restart and Android reboot do not lose files, packages, user, or SSH host identity. Export backup off-device. Exclude private keys from repository. Test restore into a separate path, then run validation.

## Acceptance criteria

| ID | Criterion | Proof |
|---|---|---|
| A1 | Android runtime ABI known | Preflight output |
| A2 | Alpine launches | /etc/alpine-release and apk --version |
| A3 | Terminal works | shell/tmux test |
| A4 | Editor works | save and reopen test file |
| A5 | File transfer works | SFTP/SCP test from LAN client |
| A6 | SSH works | key-authenticated remote login |
| A7 | Persistence works | reboot test |
| A8 | Backup works | archive listing and checksum |
| A9 | Restore works | restore to alternate rootfs and validate |
| A10 | Android remains intact | normal Android boot and apps work |

## Rollback

Stop the runtime and rename or remove only the dedicated Alpine directory after exporting user data. Do not remove Android app data unless explicitly approved. Initial implementation does not alter boot or partition state.
