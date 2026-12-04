# Building the SimulIDE 1.1.0-SR2 arm64 package

This document reproduces `simulide_1.1.0-SR2-1_arm64.deb`, the Raspberry Pi 5 /
Debian 12 Bookworm build of SimulIDE 1.1.0-SR2.

The build ran natively on an Oracle aarch64 VPS in a Debian 12 arm64
container capped at two CPUs. The target system is Raspberry Pi 5 with
Debian 12 Bookworm (glibc 2.36).

---

## 1. Pinned source

| Component | Value |
| :--- | :--- |
| Repository | <https://github.com/Arcachofo/SimuliDE_110> |
| Commit | `b169436c472515818fece8d9eb44b24814b20e75` |
| Source archive | `source/simulide-1.1.0-SR2-source.tar.gz` |
| Source SHA-256 | `85d6eebff394253c4129e95fec05c22ae25c91d8bfdbdb88b4c870ab62295ecf` |
| Upstream version | 1.1.0-SR2 (from `SimulIDE.pro`) |

The repository has no release tags. The archive in `source/` was generated
from the commit above with `git archive`, so it contains the exact upstream
tree without `.git`.

## 2. Build environment

The build container is `debian:12` on the Oracle aarch64 VPS:

```text
Debian 12 Bookworm arm64
Qt 5.15.8
qmake 3.1
GCC 12.2.0
GNU Make 4.3
```

Build dependencies:

```bash
apt-get install -y --no-install-recommends \
  build-essential ca-certificates git \
  qtbase5-dev qtbase5-dev-tools qt5-qmake qtchooser \
  libqt5svg5-dev qtmultimedia5-dev libqt5serialport5-dev qttools5-dev-tools \
  libgl1-mesa-dev \
  dpkg-dev fakeroot
```

The runtime test container additionally uses `xvfb`, `xauth`, `xdotool`, and
ImageMagick.

## 3. arm64 patches

The bundled AngelScript is version 2.35.1. It has no Linux/AArch64 native
calling convention and its optional JIT emits x86/x86-64 machine code. Two
patches make the scripted-component support work on arm64:

```text
patches/0001-disable-angelscript-jit-on-non-x86.patch
patches/0002-add-arm64-angelscript-native-calling-conventions.patch
```

`0001` enables the JIT only on x86/x86-64, leaves `m_jit` null on arm64, and
compiles the x86-only JIT implementation files only on x86. AngelScript then
uses its portable interpreter rather than attempting to execute x86 code.

`0002` adds the AArch64 native system-call path. It is based on the
`as_callfunc_arm64.cpp` and `as_callfunc_arm64_gcc.S` implementation from
upstream AngelScript, adds the `AS_ARM64` configuration branch to
`as_config.h`, and adds the assembly source to the qmake project. Without
this patch the ARM64 link fails with an undefined
`CallSystemFunctionNative` symbol.

Both patches are applied before configuring qmake.

## 4. Build the application

```bash
tar xzf source/simulide-1.1.0-SR2-source.tar.gz -C /work
cd /work/src
patch -p1 < /path/to/0001-disable-angelscript-jit-on-non-x86.patch
patch -p1 < /path/to/0002-add-arm64-angelscript-native-calling-conventions.patch

cd build_XX
qmake
make -j2
```

The qmake project copies the runtime resources into:

```text
build_XX/executables/SimulIDE_1.1.0-SR2/
├── simulide
├── data/
└── examples/
```

`lrelease` is run automatically before linking; the Qt translations are
compiled into the executable through `src/application.qrc`.

## 5. Build the Debian package

Run the packaging script inside the build container:

```bash
WORKDIR=/work ./scripts/package-deb.sh
```

The script:

- installs the application under `/usr/lib/simulide/`;
- installs `/usr/bin/simulide` as a launcher;
- installs a desktop entry and hicolor icons;
- installs the corrected AppStream metadata and documentation;
- computes library dependencies with `dpkg-shlibdeps`;
- builds the `.deb` with `dpkg-deb -Zxz -z6`.

The result is:

```text
out/simulide_1.1.0-SR2-1_arm64.deb
```

## 6. Testing

The package was installed in a clean Debian 12 arm64 container and launched
under Xvfb. A scripted example was used so the AngelScript path was exercised:

```bash
xvfb-run -a simulide \
  /usr/lib/simulide/examples/Scripted/I2C_Digipot/I2CDigipot_test.sim1
```

The main window title was `SimulIDE-1.1.0-SR2 - I2CDigipot_test.sim1`. The
component sets loaded from `/usr/lib/simulide/data`, the scripted TWI
component initialized (`twi setup() OK`), the attached AVR firmware loaded,
and the application remained running. This verifies both the arm64
AngelScript calling convention and the disabled x86 JIT path.

To test on the target:

```bash
sudo apt install ./simulide_1.1.0-SR2-1_arm64.deb
simulide
```

The final package was reinstalled on the Raspberry Pi 5; its desktop entry
passed `desktop-file-validate`, and `ldd /usr/lib/simulide/simulide` reported
no missing libraries.

## 7. Notes

- SimulIDE is licensed under AGPL-3.0+ (with some contributed files under
  GPL-3.0+). The full upstream notices are installed under
  `/usr/share/doc/simulide/`.
- The package does not include microcontroller toolchains such as `avr-gcc`,
  `gputils`, `sdcc`, or the Arduino IDE. Those are optional external tools
  used by the editor/debugger.
- `libqt5multimedia5-plugins` is a `Recommends`, so the default `apt install`
  includes Qt Multimedia's audio plugins while still allowing a minimal
  `--no-install-recommends` installation.
