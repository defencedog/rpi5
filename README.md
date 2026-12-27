# Raspberry Pi 5 — Tools, Builds & Notes

Personal collection of utilities, ARM64 backports, engineering tools, and configuration guides tested on **Raspberry Pi 5** (Raspberry Pi OS Bookworm / ARM64).

---

## Contents

### Tools & Packages
- **[Engineering Java Calculators Suite](./files_tools/Calculators_Java/README.md)** (`files_tools/Calculators_Java/`) — Unified Linux **Zenity** launcher, custom icon set, and Start Menu integration for 16 classic Java engineering calculators (Steam/J & HEI Condenser, TankCalc, MathPad Thermodynamic/Math Suite, GaX Psychrometrics, and Harvey Mudd ODE Toolkit). *Requires Linux desktop + user-provided Java 17 LTS.*
- **[CircuitJS1 Desktop Mod 1.3.2](./files_tools/circuitjs1-desktop-mod-1.3.2-rpi5/README.md)** (`files_tools/circuitjs1-desktop-mod-1.3.2-rpi5/`) — ARM64 Debian package of the interactive circuit simulator for Debian 12 Bookworm / Raspberry Pi 5. The 115 MiB `.deb` is stored as split 7z volumes because GitHub's per-file limit is 100 MiB; see the release README to reassemble and install it.
- **[Falkon 26.12.0 with private Qt 6.10.2](./files_tools/falkon-26.12.0-qt610-rpi5/README.md)** (`files_tools/falkon-26.12.0-qt610-rpi5/`) — ARM64 Debian package of KDE Falkon 26.12.0 for Debian 12 Bookworm / Raspberry Pi 5, bundled with a private Qt 6.10.2 / QtWebEngine 6.10.2 (Chromium 134) runtime under `/opt/falkon-qt6` for modern CSS and CHIPS/`Partitioned` cookie support without touching system Qt 6.4.2. The 106 MiB `.deb` is stored as split 7z volumes; see the release README to reassemble and install it.
- **[droidcam-cli 2.2.0](./files_tools/droidcam-cli/README.md)** (`files_tools/droidcam-cli/`) — ARM64 `.deb` of the DroidCam command-line client, built from upstream v2.2.0 for Debian 12 Bookworm, to use an Android/iOS phone as a webcam through a standard `v4l2loopback` device. GUI and kernel module are not included.
- **[google-drive-ocamlfuse 0.9.0](./files_tools/google-drive-ocamlfuse/README.md)** (`files_tools/google-drive-ocamlfuse/`) — ARM64 `.deb` for mounting Google Drive as a local FUSE filesystem on Debian 12 Bookworm, with manual OAuth login and `/media/gdrive` mount instructions.
- **[Pinta 3.1.2 for Raspberry Pi 5](./files_tools/pinta-3.1.2-rpi5/README.md)** (`files_tools/pinta-3.1.2-rpi5/`) — Unofficial self-contained ARM64 `.deb` backport of Pinta 3.1.2 targeting Raspberry Pi OS Bookworm (GTK 4.8 / libadwaita 1.2).
- **[Qucs-S 26.2.0 with ngspice 47](./files_tools/qucs-s-26.2.0-rpi5/README.md)** (`files_tools/qucs-s-26.2.0-rpi5/`) — Tested ARM64 `.deb` of the Qucs-S Qt6 schematic capture and simulation front-end for Debian 12 Bookworm / Raspberry Pi 5, with ngspice 47 bundled privately under `/usr/lib/qucs-s/ngspice` (no conflict with Debian's ngspice 39.3).
- **[SimulIDE 1.1.0-SR2](./files_tools/simulide-1.1.0-SR2-rpi5/README.md)** (`files_tools/simulide-1.1.0-SR2-rpi5/`) — ARM64 `.deb` of the real-time electronic circuit simulator for Debian 12 Bookworm / Raspberry Pi 5, built from the `Arcachofo/SimuliDE_110` repo. Includes a backported AngelScript AArch64 calling convention and disables the x86-only JIT so scripted microcontroller examples work.
- **[Strata 1.5.1](./files_tools/strata/README.md)** (`files_tools/strata/`) — ARM64 Debian 12 Bookworm package (`GLIBC_2.35`, RAR-free, updater disabled) of the keyboard-first Linux file manager, built from unmodified upstream `v1.5.1` source inside a `debian:12` container. Includes the xrdp/no-DRI3 CPU-renderer launch wrapper, build/packaging notes, and reusable Proxmox release workflow scripts.
- **[rpi5-mon](./rpi5-mon/README.md)** (`rpi5-mon/`) — Lightweight Bash hardware monitoring helper for Raspberry Pi 5 (BCM2712 ARM64), optimized for SSH and Termux.
- **[Generic I2C1 & INA219 Power Monitoring Suite](./i2c_enable/README.md)** (`i2c_enable/`) — Generic 40-pin `I2C1` (`Pin 3 GPIO2/SDA1`, `Pin 5 GPIO3/SCL1`) setup via `dtparam=i2c_arm=on` without hardcoded sensor overlays, wiring schematic for high-side `INA219` upstream of an `HW-688` buck (`19.5V -> 5V USB-C`), manual `ina219-bind.sh` binding & `R100` (`100000 µΩ`) shunt calibration helper for native `ina2xx.ko.xz`, and standalone unprivileged `ina219-read.sh` readout script + guide.

### Guides & Notes
- **[MPV & FFmpeg VPU Hardware Acceleration](./MPV_FFPLAY_VPU_Acceleration.md)** — Custom-compiling `mpv` and `ffmpeg` with hardware-accelerated video decoding and AAC support.
- **[Chinese Input & Fonts for LibreCAD](./Enable_Chinese_Fonts_LibreCAD.md)** — Enabling `zh_CN.UTF-8` locale and Google Pinyin input on Raspberry Pi OS.

---

## Featured: Engineering Java Calculators Suite

![Engineering Calculators Suite Launcher on Raspberry Pi 5](./files_tools/Calculators_Java/launcher-rpi5.png)

See [files_tools/Calculators_Java/README.md](./files_tools/Calculators_Java/README.md) for installation and usage instructions.
