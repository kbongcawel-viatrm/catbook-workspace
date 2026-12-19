# Xiaomi Mi TV Stick 4K AYFR0 — Ubuntu ADB toolkit

This variant runs on the **Ubuntu environment on the Vivo Y11**. Ubuntu is the ADB host; the Xiaomi TV Stick is the remote ADB target.

## Topology

```text
Vivo Y11 (Ubuntu userspace / Termux)
  └── adb client over Wi-Fi
        └── Xiaomi Mi TV Stick 4K (AYFR0 / soul)
            LAN IP: 192.168.2.239
            ADB TCP port: 5555 (if enabled)
```

## Requirements

- Ubuntu userspace with `bash`, `adb` (Android platform-tools), and network access.
- ADB over TCP/IP enabled on the TV Stick and the phone/Ubuntu host authorized by the TV.
- The TV and phone must be on a network that permits client-to-client traffic.

If `adb` is not installed, the script attempts to install `android-tools-adb` using apt. In a restricted/proot Ubuntu environment, install it manually if the package installation cannot run.

## Install and run

From Ubuntu on the Vivo Y11:

```bash
sudo apt update
sudo apt install -y android-tools-adb
curl -fL https://raw.githubusercontent.com/kbongcawel-viatrm/catbook-workspace/feat/xiaomi-mi-tv-ayfr0-ubuntu-adb-toolkit/xiaomi-mi-tv-ayfr0/ubuntu.sh -o ubuntu.sh
chmod +x ubuntu.sh

# Connect and collect a diagnostic snapshot first
./ubuntu.sh audit
```

Other commands:

```bash
./ubuntu.sh status
./ubuntu.sh debloat
./ubuntu.sh restore
```

Debloat requires typing `DISABLE`. It uses `pm disable-user --user 0`, never `pm uninstall`, and records only confirmed successful disables for restoration. The package list is intentionally conservative.

## ADB connection notes

Default target is `192.168.2.239:5555`. Override it if needed:

```bash
ADB_HOST=192.168.2.239 ADB_PORT=5555 ./ubuntu.sh audit
```

Check the connection manually:

```bash
adb connect 192.168.2.239:5555
adb devices -l
```

**USB debugging alone is not sufficient for this Wi-Fi topology.** The TV must expose ADB over TCP/IP (for example, a firmware-provided “ADB over network” option, or a supported wireless-debugging workflow). If the TV only offers USB debugging and no way to enable network ADB, this topology cannot connect until a one-time authorized USB/ADB setup enables TCP/IP. Android 11 wireless debugging may use a dynamically assigned pairing and connection port; in that case use the displayed connection port rather than assuming 5555.

## Output

Snapshots and the restore list are stored under:

```text
~/ayfr0-ubuntu-toolkit/
```

The script has not been live-tested against the TV. Run `audit`, inspect its output, and verify the model before running `debloat`.
