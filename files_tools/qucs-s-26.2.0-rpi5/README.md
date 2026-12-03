# Qucs-S 26.2.0 with ngspice 47 for Raspberry Pi 5

| | |
| :--- | :--- |
| **Package** | `qucs-s_26.2.0-1_arm64.deb` |
| **Target** | Debian 12 Bookworm / Raspberry Pi 5 / aarch64 |
| **Upstream** | [ra3xdh/qucs_s](https://github.com/ra3xdh/qucs_s) tag `26.2.0` |
| **Bundled simulator** | ngspice 47, private prefix `/usr/lib/qucs-s/ngspice` |
| **Qt** | 6.4.2 (Debian 12 Bookworm) |
| **License** | Qucs-S GPL-2.0; ngspice Modified BSD |
| **Package size** | 7,143,872 bytes (6.9 MiB) |
| **SHA-256** | `37925bc6008c87aebe46012e1a605d8857c160b623fb255d0ce0de1f5e0d1bcd` |

Qucs-S is the Qt6 schematic capture and simulation front-end of the Qucs
project, extended to drive SPICE engines such as ngspice. This directory
contains an unofficial **arm64 Debian package for Raspberry Pi 5 / Debian 12
Bookworm**, built from the official Qucs-S 26.2.0 release tarball and bundled
with **ngspice 47**.

> **Status:** built and tested on 2026-12-03. The prebuilt `.deb` and
> `.sha256` are included. All Raspberry Pi 5 smoke tests passed, including
> the bundled ngspice 47 divider simulation and a full Qucs-S `--run`
> simulation through the private simulator.

---

## 1. Target and build environment

| Item | Value |
| :--- | :--- |
| Hardware target | Raspberry Pi 5 |
| Target OS | Debian GNU/Linux 12 (bookworm), Raspberry Pi OS 64-bit |
| Target architecture | `aarch64` / `arm64` |
| Target glibc | `2.36` |
| Target Qt runtime | `6.4.2` (Debian 12 packages) |
| Build host | Oracle VPS (native aarch64), Debian 12 arm64 Docker container `qucs-s-arm64`, 2-CPU cap |
| Build compiler | GCC 12.2.0 |
| Build system | CMake 3.25, Ninja |
| Qucs-S | `26.2.0` |
| ngspice | `47` |
| Build date | 2026-12-03 |

The final artifact was built natively on an Oracle aarch64 VPS in a Debian 12
arm64 container. An earlier Proxmox/QEMU build was abandoned after host power
failures; the completed object files were reused for the native Oracle build.
See [BUILD.md](./BUILD.md) for the full recipe and both host layouts.

Qucs-S 26.2.0 builds against Debian 12's Qt 6.4.2 through its documented
C++17 compatibility path (`Qt < 6.7`). No newer Qt runtime is required.

---

## 2. Why ngspice is bundled

Qucs-S does not include a simulator. It normally expects an `ngspice` binary
on `PATH`.

Debian 12 Bookworm ships **ngspice 39.3**, but Qucs-S 26.2.0 microstrip-line
simulation requires **ngspice >= 45**. This package therefore bundles
**ngspice 47** in a private prefix:

```text
/usr/lib/qucs-s/ngspice/bin/ngspice
/usr/lib/qucs-s/ngspice/share/ngspice/
/usr/lib/qucs-s/ngspice/lib/ngspice/
```

A small source patch makes this path the default `NgspiceExecutable`, both on
first run and as a runtime fallback:

- `patches/0001-bundled-ngspice-path.patch`

The patch changes three files:

- `qucs/settings.cpp` — default simulator path;
- `qucs/qucs.cpp` — first-run simulator discovery and fallback;
- `qucs/extsimkernels/ngspice.cpp` — fallback when the configured path is
  missing.

Because the prefix is private, the package **does not conflict with Debian's
`ngspice` package**. Both can be installed at the same time. Qucs-S uses the
bundled 47 by default; another ngspice can be selected in the Qucs-S
simulator settings if desired.

---

## 3. Directory contents

| File | Purpose |
| :--- | :--- |
| `qucs-s_26.2.0-1_arm64.deb` | Prebuilt, tested aarch64 package |
| `qucs-s_26.2.0-1_arm64.deb.sha256` | Package checksum |
| `README.md` | This guide |
| `BUILD.md` | Reproducible build instructions |
| `patches/0001-bundled-ngspice-path.patch` | Required Qucs-S patch for the bundled simulator path |
| `scripts/package.sh` | Packaging script used inside the build container |
| `scripts/test-on-rpi5.sh` | Install and smoke-test script used on the Raspberry Pi 5 |
| `tests/divider.cir` | Minimal ngspice DC smoke test |

Verify the package before installing:

```bash
sha256sum -c qucs-s_26.2.0-1_arm64.deb.sha256
```

The checksum is also recorded in the provenance table below and stored next
to the artifact.

---

## 4. Install

Simulate the installation first and check that `apt` does not remove or
downgrade unrelated packages:

```bash
sudo apt-get install -s ./qucs-s_26.2.0-1_arm64.deb
```

If the simulation is clean, install it:

```bash
sudo apt update
sudo apt-get install ./qucs-s_26.2.0-1_arm64.deb
```

`apt` resolves the runtime dependencies. The computed set is Bookworm Qt 6.4.2
Core/Gui/Widgets/PrintSupport/Svg/SvgWidgets, `libc6`, `libstdc++6`,
`libgcc-s1`, `libgomp1`, plus `qt6-qpa-plugins`, which provides the `xcb` and
`offscreen` Qt platform plugins. `qt6-wayland` is a recommended package for
pure Wayland sessions. The exact set is recorded in the package metadata:

```bash
dpkg-deb -I qucs-s_26.2.0-1_arm64.deb
```

Verify the installation:

```bash
dpkg-query -W -f='${Package} ${Version} ${Architecture}\n' qucs-s
qucs-s --version
/usr/lib/qucs-s/ngspice/bin/ngspice -v
```

On a headless SSH session, prefix GUI commands with
`QT_QPA_PLATFORM=offscreen`:

```bash
QT_QPA_PLATFORM=offscreen qucs-s --version
```

Uninstall with:

```bash
sudo apt remove qucs-s
```

---

## 5. Bundled ngspice

Check the version and run the DC smoke test:

```bash
/usr/lib/qucs-s/ngspice/bin/ngspice -v
/usr/lib/qucs-s/ngspice/bin/ngspice -b tests/divider.cir
```

`tests/divider.cir` is a 10 V source with a 1 kΩ / 1 kΩ divider; node 2 must
settle at **5 V**.

Qucs-S stores the simulator path in
`~/.config/qucs/qucs_s.conf` after first run. The patched default is:

```ini
NgspiceExecutable=/usr/lib/qucs-s/ngspice/bin/ngspice
```

To use a different ngspice (for example Debian's `/usr/bin/ngspice`, if
installed), change `NgspiceExecutable` in the Qucs-S application settings or
edit that configuration key. The private bundle remains available at the path
above.

The bundled ngspice is configured without X11 and without readline, which is
sufficient for Qucs-S batch simulation. XSPICE is enabled; the exact
configure summary is recorded in the build log.

---

## 6. Usage

### Graphical user interface

Launch **Qucs-S** from the desktop application menu, or run:

```bash
qucs-s
```

The package installs **248 `.sch` examples** under:

```text
/usr/share/qucs-s/examples/
```

The `ngspice` category alone contains 109 examples:

```text
/usr/share/qucs-s/examples/ngspice/
```

On this Raspberry Pi 5, a writable copy of the full example tree was placed
at:

```text
/home/ukhan/QucsWorkspace/examples/
```

The installed tree is root-owned and read-only; use the workspace copy when
editing examples. Open an example from the GUI with **File → Open**, or pass
it on the command line:

```bash
qucs-s /home/ukhan/QucsWorkspace/examples/ngspice/Devices/diode.sch
```

The main window provides schematic capture, simulation setup, and the data
display. The helper tools are installed as separate commands:

```text
qucs-filter          qucs-attenuator       qucs-transcalc
qucs-powercombining  qucs-activefilter     qucs-s-spar-viewer
rxcalc               qucsator_rf
```

### Generate an ngspice netlist from a schematic

```bash
QT_QPA_PLATFORM=offscreen qucs-s \
  -n -i input.sch -o output.cir --ngspice
```

- `-n` / `--netlist` — convert the schematic to a netlist;
- `-i` / `--input` — input `.sch` file;
- `-o` / `--output` — output netlist file;
- `--ngspice` — emit an ngspice netlist.

To run the simulation immediately and write a Qucs data set:

```bash
QT_QPA_PLATFORM=offscreen qucs-s \
  -n -i input.sch -o output.dat --ngspice --run
```

For a system example:

```bash
cp /usr/share/qucs-s/examples/ngspice/Devices/diode.sch /tmp/diode.sch
QT_QPA_PLATFORM=offscreen qucs-s \
  -n -i /tmp/diode.sch -o /tmp/diode.cir --ngspice
```

### Run ngspice directly

```bash
/usr/lib/qucs-s/ngspice/bin/ngspice -b mycircuit.cir
```

or interactively:

```bash
/usr/lib/qucs-s/ngspice/bin/ngspice mycircuit.cir
```

---

## 7. Troubleshooting

### Qt platform plugin errors

If Qt reports a missing `xcb` or `offscreen` platform plugin, make sure
`qt6-qpa-plugins` is installed:

```bash
sudo apt install qt6-qpa-plugins
```

For pure Wayland sessions, `qt6-wayland` is recommended (declared as
`Recommends` by the package).

### `No simulators found automatically`

The package should detect the bundled ngspice on first run. If it does not,
check that the binary is present and executable:

```bash
ls -l /usr/lib/qucs-s/ngspice/bin/ngspice
```

Then set the simulator path in the Qucs-S settings, or reset the user
configuration:

```bash
mv ~/.config/qucs/qucs_s.conf ~/.config/qucs/qucs_s.conf.bak
qucs-s
```

### Microstrip simulation errors

Microstrip components need ngspice >= 45. Confirm Qucs-S is using the bundled
version:

```bash
/usr/lib/qucs-s/ngspice/bin/ngspice -v
```

and check `NgspiceExecutable` in `~/.config/qucs/qucs_s.conf`.

### A dependency is missing

Install the package through `apt` rather than `dpkg -i`, so that runtime
dependencies are resolved:

```bash
sudo apt-get install ./qucs-s_26.2.0-1_arm64.deb
```

---

## 8. Build and provenance

| Item | Value |
| :--- | :--- |
| Qucs-S source | <https://github.com/ra3xdh/qucs_s/releases/download/26.2.0/qucs-s-26.2.0.tar.gz> |
| Qucs-S SHA-256 | `2e9b6ab18c47b3e60e612666c7da41fa4c85ceae70dfea35dbdf4f8695bfd06a` |
| ngspice source | <https://downloads.sourceforge.net/project/ngspice/ng-spice-rework/47/ngspice-47.tar.gz> |
| ngspice SHA-256 | `894e649651f1838a14095e5a5439e7d3aa63e87ede14d283173fda4fcdef675f` |
| Package version | `26.2.0-1` |
| Package architecture | `arm64` |
| Package size | 7,143,872 bytes (6.9 MiB) |
| Package SHA-256 | `37925bc6008c87aebe46012e1a605d8857c160b623fb255d0ce0de1f5e0d1bcd` |
| Bundled ngspice prefix | `/usr/lib/qucs-s/ngspice` |
| Source patch | `patches/0001-bundled-ngspice-path.patch` |
| Build host | Oracle VPS, native aarch64 Debian 12 container |
| Tested on | Raspberry Pi 5, Debian 12 Bookworm, 2026-12-03 |
| Build recipe | [BUILD.md](./BUILD.md) |

The package is built from the official release tarballs, not from a git
checkout. The tarball already contains the `qucsator_rf`, `rxcalc`, and
`qucs-s-spar-viewer` subprojects.

The artifact SHA-256 is stored in `qucs-s_26.2.0-1_arm64.deb.sha256` and is
listed above. The installed package documentation includes both licenses and
the source patch under `/usr/share/doc/qucs-s/`.

---

## 9. Test results

The final package was installed on the Raspberry Pi 5 with:

```bash
sudo apt-get install ./qucs-s_26.2.0-1_arm64.deb
```

Results (2026-12-03):

- the install simulation was clean; `apt` pulled only the expected Qt6
  runtime packages (`libqt6printsupport6`, `qt6-wayland` and its dependencies);
- `qucs-s --version` and `--help` work;
- `QT_QPA_PLATFORM=offscreen timeout 20 qucs-s` starts and stays running;
- the bundled simulator reports `ngspice-47`;
- the divider test yields `V(2) = 5.000000e+00`;
- schematic-to-netlist conversion writes `/tmp/diode.cir`;
- `qucs-s ... --ngspice --run` writes `/tmp/diode.dat` through the bundled
  simulator;
- `strings /usr/bin/qucs-s` contains
  `/usr/lib/qucs-s/ngspice/bin/ngspice`;
- no `~/.config/qucs/qucs_s.conf` was created by the non-interactive batch
  tests; the patched compiled-in default is the bundled path, and the setting
  is written when the GUI is run interactively and closed normally;
- the installed binaries need at most `GLIBC_2.35` (Qucs-S) and
  `GLIBC_2.34` (ngspice), below the Pi's glibc 2.36.

The reproducible install/test script is `scripts/test-on-rpi5.sh`. It expects
the `.deb` and `.sha256` in the same directory and uses the local `rpi5` SSH
host alias.

---

## 10. Rollback

```bash
sudo apt remove qucs-s
```

The package does not enable services, install kernel modules, or modify
system-wide configuration. Removing it leaves `~/.config/qucs/` and any user
schematics/data untouched; delete that directory manually if a full reset is
wanted.

---

## 11. License

- **Qucs-S** is distributed under the GNU General Public License v2.0. The
  upstream license text is installed as
  `/usr/share/doc/qucs-s/copyright`.
- **ngspice 47** is distributed under the Modified BSD license (with a few
  differently licensed files, as described in its `COPYING`). The upstream
  license text is installed as
  `/usr/share/doc/qucs-s/ngspice-COPYING`.

This is an unofficial community build for Raspberry Pi 5. It is not
affiliated with the Qucs-S or ngspice projects.
