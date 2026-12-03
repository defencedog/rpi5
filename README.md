# Raspberry Pi 5 — Tools, Builds & Notes

Personal collection of utilities, ARM64 backports, engineering tools, and configuration guides tested on **Raspberry Pi 5** (Raspberry Pi OS Bookworm / ARM64).

---

## Contents

### Tools & Packages
- **[Engineering Java Calculators Suite](./files_tools/Calculators_Java/README.md)** (`files_tools/Calculators_Java/`) — Unified Linux **Zenity** launcher, custom icon set, and Start Menu integration for 16 classic Java engineering calculators (Steam/J & HEI Condenser, TankCalc, MathPad Thermodynamic/Math Suite, GaX Psychrometrics, and Harvey Mudd ODE Toolkit). *Requires Linux desktop + user-provided Java 17 LTS.*
- **[droidcam-cli 2.2.0](./files_tools/droidcam-cli/README.md)** (`files_tools/droidcam-cli/`) — ARM64 `.deb` of the DroidCam command-line client, built from upstream v2.2.0 for Debian 12 Bookworm, to use an Android/iOS phone as a webcam through a standard `v4l2loopback` device. GUI and kernel module are not included.
- **[google-drive-ocamlfuse 0.9.0](./files_tools/google-drive-ocamlfuse/README.md)** (`files_tools/google-drive-ocamlfuse/`) — ARM64 `.deb` for mounting Google Drive as a local FUSE filesystem on Debian 12 Bookworm, with manual OAuth login and `/media/gdrive` mount instructions.
- **[Pinta 3.1.2 for Raspberry Pi 5](./files_tools/pinta-3.1.2-rpi5/README.md)** (`files_tools/pinta-3.1.2-rpi5/`) — Unofficial self-contained ARM64 `.deb` backport of Pinta 3.1.2 targeting Raspberry Pi OS Bookworm (GTK 4.8 / libadwaita 1.2).
- **[Qucs-S 26.2.0 with ngspice 47](./files_tools/qucs-s-26.2.0-rpi5/README.md)** (`files_tools/qucs-s-26.2.0-rpi5/`) — Tested ARM64 `.deb` of the Qucs-S Qt6 schematic capture and simulation front-end for Debian 12 Bookworm / Raspberry Pi 5, with ngspice 47 bundled privately under `/usr/lib/qucs-s/ngspice` (no conflict with Debian's ngspice 39.3).
- **[rpi5-mon](./rpi5-mon/README.md)** (`rpi5-mon/`) — Lightweight Bash hardware monitoring helper for Raspberry Pi 5 (BCM2712 ARM64), optimized for SSH and Termux.

### Guides & Notes
- **[MPV & FFmpeg VPU Hardware Acceleration](./MPV_FFPLAY_VPU_Acceleration.md)** — Custom-compiling `mpv` and `ffmpeg` with hardware-accelerated video decoding and AAC support.
- **[Chinese Input & Fonts for LibreCAD](./Enable_Chinese_Fonts_LibreCAD.md)** — Enabling `zh_CN.UTF-8` locale and Google Pinyin input on Raspberry Pi OS.

---

## Featured: Engineering Java Calculators Suite

![Engineering Calculators Suite Launcher on Raspberry Pi 5](./files_tools/Calculators_Java/launcher-rpi5.png)

See [files_tools/Calculators_Java/README.md](./files_tools/Calculators_Java/README.md) for installation and usage instructions.
