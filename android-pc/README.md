# Alpine Linux on Xiaomi Mi TV Stick 4K (MiTV-AYFR0)

This installs an **Alpine Linux userspace matching the Termux ABI** inside Termux using PRoot. The installer selects Alpine `armv7` for 32-bit ARM Termux (`dpkg --print-architecture` = `arm`, as on this device) and `aarch64` for 64-bit Termux. It does not replace Android, boot a separate kernel, repartition storage, or flash firmware. Alpine applications use the Android host kernel.

## Target device

- Xiaomi TV Stick 4K (2022), `MiTV-AYFR0` / `soul`
- Amlogic S905Y4, ARM Cortex-A35, aarch64
- Android TV 11; 2 GB RAM and 8 GB storage

## Start Termux

Open the Termux app on the TV. From a computer with ADB access, this commonly opens its launcher:

```sh
adb shell monkey -p com.termux 1
```

Run the following **inside Termux**, not in Android's restricted `adb shell`:

```sh
pkg update -y
pkg install -y git bash curl tar coreutils proot make
termux-setup-storage   # optional; approve the Android permission prompt
```

If `make` is unavailable, use the Bash commands below directly.

## Install Alpine

```sh
git clone --branch android-pc https://github.com/kbongcawel-viatrm/catbook-workspace.git
cd catbook-workspace/android-pc
bash scripts/install-alpine.sh --dry-run
bash scripts/install-alpine.sh
```

Or use Make:

```sh
make check
make dry-run
make install
```

The installer checks Termux and detects its package/kernel architecture, installs host dependencies, downloads the official Alpine 3.25.1 `armv7` or `aarch64` minirootfs as appropriate, verifies SHA-256, extracts it to `$HOME/alpine`, configures v3.25 repositories and DNS, and installs the base packages. Re-running without `--force` preserves an existing rootfs and exits.

## Installed packages

Base packages: `ca-certificates`, `tzdata`, `bash`, `busybox-extras`, `curl`, `wget`, `nano`, `git`, `lynx`, and `neofetch` (with `fastfetch` as fallback if neofetch is unavailable).

`lynx` is a text browser and works without a graphical display. To install optional GUI client packages:

```sh
bash scripts/install-alpine.sh --gui
```

This installs `netsurf`, `openbox`, `xterm`, `dbus`, `fontconfig`, and `ttf-dejavu`. NetSurf is the lightweight graphical browser; it is best suited to simpler pages and is not a Chromium-equivalent for modern web apps. Firefox is available as a larger optional alternative (`apk add firefox`, about 252 MiB installed). It does **not** make a desktop appear automatically. A separate Termux:X11 Android APK and Termux host package are required. In Termux, install the host package from the X11 repository:

```sh
pkg install x11-repo
pkg install termux-x11-nightly
```

Install the matching Termux:X11 Android APK from the official project releases, open the Termux:X11 app, then start the X server from Termux (the project documents the exact launch flags for its current release):

```sh
termux-x11 :0 &
export DISPLAY=:0
~/start-alpine
```

Inside Alpine, try:

```sh
export DISPLAY=:0
openbox-session &
firefox
```

The X11 socket must be passed into PRoot by the launcher for this path to work; check the launcher script and the current Termux:X11 documentation if the display cannot connect. Rendering/performance depends on the Termux:X11 release, Android graphics drivers and memory. **No GPU acceleration, hardware video decoding, or stable graphical performance is promised.** With 2 GB RAM, close other apps and avoid heavy pages. Firefox and its dependencies can consume substantial storage on an 8 GB device.

## Recover an existing Alpine rootfs and launch

If the rootfs was extracted but the original installer stopped before creating `~/start-alpine`, run these commands from the repository's `android-pc` directory in Termux:

```sh
unset LD_PRELOAD
bash scripts/diagnose-proot.sh
bash scripts/recover-alpine.sh
```

The recovery script uses BusyBox directly inside PRoot, updates Alpine repositories, installs the base command-line packages and timezone database, verifies `/usr/share/zoneinfo/Asia/Manila`, and installs the standalone launcher at `~/start-alpine`. It does not delete or re-extract the existing rootfs.

Start Alpine:

```sh
~/start-alpine
```

The launcher is also maintained in the repository as `scripts/start-alpine.sh`. It clears Termux's `LD_PRELOAD`, binds `/dev` and `/proc`, optionally binds shared storage and the Termux:X11 socket, and starts the Alpine BusyBox shell.

## Launch and use

```sh
~/start-alpine
```

Inside Alpine:

```sh
neofetch || fastfetch
lynx https://alpinelinux.org
apk update
apk add <package>
exit
```

If Termux shared-storage permission was granted, shared files are available at `/mnt/shared`.

## Validation

On a development machine with Bash:

```sh
bash -n scripts/install-alpine.sh
bash -n tests/sanity.sh
bash tests/sanity.sh
```

On Termux, `make check` runs the same checks. `--dry-run` validates the environment and prints planned actions without downloading or writing the rootfs.

## PRoot permission diagnostics

If Alpine package installation reports `Permission denied` while extracting timezone files or updating the APK database, run the diagnostic script from Termux:

```sh
cd ~/catbook-workspace/android-pc
bash scripts/diagnose-proot.sh
```

It reports Termux identity, Alpine directory permissions, the contents of Alpine's `/bin`, shell/BusyBox/APK file presence and executability, symlink targets, and available storage. If `/bin/sh` is present and executable, it also reports PRoot identity and write tests for `/tmp`, `/lib/apk`, `/lib/apk/db`, and `/usr/share/zoneinfo`. It unsets Termux's `LD_PRELOAD` before starting PRoot. The write tests create and immediately remove uniquely named temporary files; they do not alter APK database contents. If the shell is missing, it clearly skips PRoot tests instead of stopping before collecting the remaining diagnostics.

Share the complete output when investigating permission failures. Do not run `apk upgrade` or repeatedly reinstall packages until the failed write location is understood.

## Recovery and removal

Back up any files under `$HOME/alpine` or `/mnt/shared` first. To remove only the Alpine userspace and launcher:

```sh
rm -rf -- "$HOME/alpine" "$HOME/start-alpine"
```

Do not use `--force` unless you intentionally want to delete the existing `$HOME/alpine` directory. Android system partitions are not modified.

## Limitations

- PRoot is not a VM or native Linux boot. It uses the Android kernel and cannot provide a separate kernel, systemd boot, kernel modules, or privileged device access.
- The installer does not configure a complete desktop session or Android hardware acceleration.
- The script supports 32-bit ARM Termux (`arm` package architecture with `armv7l`/`armv8l`/`arm` kernel report) using Alpine `armv7`, and 64-bit Termux (`aarch64`) using Alpine `aarch64`. Other combinations are rejected.
- Alpine minirootfs is pinned to 3.25.1 and repositories to v3.25. Review/update both together when upgrading.

## References

- LinuxNDrOID guide: https://www.linuxndroid.com/2020/09/how-to-install-alpine-os-on-android.html?m=1
- Alpine downloads: https://alpinelinux.org/downloads/
- Alpine ARMv7 and aarch64 minirootfs: https://dl-cdn.alpinelinux.org/alpine/v3.25/releases/armv7/ and https://dl-cdn.alpinelinux.org/alpine/v3.25/releases/aarch64/
- Termux: https://github.com/termux/termux-app
- PRoot: https://proot-me.github.io/
- Termux:X11: https://github.com/termux/termux-x11
