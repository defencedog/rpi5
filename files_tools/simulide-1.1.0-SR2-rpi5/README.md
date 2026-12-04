# SimulIDE 1.1.0-SR2 for Raspberry Pi 5

ARM64 Debian package of **SimulIDE 1.1.0-SR2**, built from the upstream
`Arcachofo/SimuliDE_110` repository and tested on Debian 12 Bookworm /
Raspberry Pi 5.

| Item | Value |
| :--- | :--- |
| Package | `simulide` |
| Version | `1.1.0-SR2-1` |
| Architecture | `arm64` |
| Target | Raspberry Pi 5, Debian 12 Bookworm (glibc 2.36) |
| Upstream | <https://github.com/Arcachofo/SimuliDE_110> |
| Upstream commit | `b169436c472515818fece8d9eb44b24814b20e75` |
| Qt | 5.15.8 |
| License | AGPL-3.0+ (some contributed files GPL-3.0+) |
| Package file | `simulide_1.1.0-SR2-1_arm64.deb` |
| Package size | 4,641,456 bytes (4.5 MiB) |
| SHA-256 | `7e936f495503618d2cb29ae327a8c98dee2182ba5ea88515ff87f9650f31eefc` |

## Overview

SimulIDE is a real-time electronic circuit simulator for analog and digital
circuits and microcontrollers (PIC, AVR, Arduino, and others). It includes a
schematic editor, animated components, an oscilloscope, a logic analyzer, a
serial monitor, a code editor, and a basic debugger.

This package contains the desktop application, its component/data library,
the bundled examples, a launcher, a desktop entry, and AppStream metadata.

## ARM64 notes: scripted components

SimulIDE's scripted microcontroller support uses AngelScript 2.35.1. Two
portability patches are applied:

```text
patches/0001-disable-angelscript-jit-on-non-x86.patch
patches/0002-add-arm64-angelscript-native-calling-conventions.patch
```

The bundled JIT emits x86/x86-64 machine code, so it is disabled on ARM64 and
AngelScript runs its portable interpreter instead. AngelScript 2.35.1 also
lacks the Linux/AArch64 native system-call path, so `0002` adds the upstream
ARM64 callfunc implementation and the `AS_ARM64` configuration. Without it,
the ARM64 build fails to link with an undefined
`CallSystemFunctionNative` symbol.

A scripted I2C example (`I2CDigipot_test.sim1`) was opened in the test
container; its script loaded and initialized, and the attached AVR firmware
loaded successfully.

## Install

On the Pi:

```bash
sudo apt install ./simulide_1.1.0-SR2-1_arm64.deb
```

The package uses Qt 5 from the Debian/Raspberry Pi OS repositories. The
default `apt` install also pulls the recommended Qt Multimedia plugins for
audio components. To keep the installation minimal:

```bash
sudo apt install --no-install-recommends ./simulide_1.1.0-SR2-1_arm64.deb
```

## Run

From the desktop menu, choose **SimulIDE**, or run:

```bash
simulide
```

Open a circuit from the command line:

```bash
simulide /usr/lib/simulide/examples/Logic/lm555-astable.sim1
```

User settings and the crash-recovery file are stored in the Qt data
directory, normally:

```text
~/.local/share/SimulIDE/
```

The installed application and its resources are under:

```text
/usr/lib/simulide/
├── simulide
├── data/
└── examples/
```

## Package contents

- `/usr/bin/simulide` — launcher
- `/usr/lib/simulide/` — binary, component data, examples
- `/usr/share/applications/com.simulide.simulide.desktop`
- `/usr/share/icons/hicolor/*/apps/simulide.png`
- `/usr/share/metainfo/com.simulide.simulide.metainfo.xml`
- `/usr/share/doc/simulide/` — upstream notices and build information

## Notes

- The editor/debugger can use external microcontroller toolchains such as
  `avr-gcc`, `gputils`, `sdcc`, or the Arduino IDE. Those are intentionally
  not bundled.
- Serial-port components need the user to have permission to access the
  relevant `/dev/tty*` device (usually membership in the `dialout` group).
- The upstream AppStream file declared GPL-3.0; the repository's `COPYING`
  is AGPL-3.0. The installed metadata has been corrected to AGPL-3.0.

## Build and verify

See [BUILD.md](BUILD.md) for the exact source pin, build commands, patches,
and package layout. The source archive and patches are included in `source/`
and `patches/`; `SHA256SUMS` contains the artifact hashes.

Built and tested on an Oracle aarch64 VPS in a Debian 12 arm64 container, then
installed in a clean Debian 12 container for GUI smoke testing. The scripted
I2C example loaded its AngelScript code and AVR firmware without errors. The
final `.deb` was also copied to the Raspberry Pi 5 and reinstalled there.
`desktop-file-validate` passed, and `ldd` reported no missing libraries.
