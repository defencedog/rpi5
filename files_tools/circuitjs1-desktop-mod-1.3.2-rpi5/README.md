# CircuitJS1 Desktop Mod 1.3.2 for Raspberry Pi 5

ARM64 Debian package of **CircuitJS1 Desktop Mod 1.3.2**, built for Debian 12
Bookworm / Raspberry Pi 5.

| Item | Value |
| :--- | :--- |
| Package | `circuitjs1-desktop-mod` |
| Version | `1.3.2-1` |
| Architecture | `arm64` |
| Target | Raspberry Pi 5, Debian 12 Bookworm |
| Installed size | 406,036 KiB |
| `.deb` size | 120,410,924 bytes (114.8 MiB) |
| SHA-256 | `bcf98061b6377277c5e03c85fb22ceb81e6ce0faceb3c57b21572dcfee1599a4` |
| Application source | <https://github.com/SEVA77/circuitjs1> |
| Upstream release | <https://sourceforge.net/projects/circuitjs1-desktop-mod.mirror/files/1.3.2/> |

The upstream 1.3.2 Linux release uses the modified NW.js runtime
`0.64.1-mod1`, which is not published for Linux arm64. This package uses the
official NW.js `0.119.2` Linux arm64 runtime instead, with the unmodified GWT
application build.

## Download and reassemble

GitHub does not allow the 115 MiB `.deb` to be stored as one file, so it is
committed as two split 7z volumes beside the other packages:

```text
files_tools/circuitjs1-desktop-mod_1.3.2-1_arm64.deb.7z.001
files_tools/circuitjs1-desktop-mod_1.3.2-1_arm64.deb.7z.002
```

Keep both volumes in the same directory and extract the first one:

```bash
cd files_tools
7z x circuitjs1-desktop-mod_1.3.2-1_arm64.deb.7z.001
sha256sum circuitjs1-desktop-mod_1.3.2-1_arm64.deb
```

Expected SHA-256:

```text
bcf98061b6377277c5e03c85fb22ceb81e6ce0faceb3c57b21572dcfee1599a4
```

7-Zip follows the numbered volumes automatically; do not concatenate or
rename the parts.

## Install

```bash
sudo apt install ./circuitjs1-desktop-mod_1.3.2-1_arm64.deb
```

The package installs the application under
`/usr/lib/circuitjs1-desktop-mod/` and provides two desktop entries:

- **CircuitJS1 Desktop Mod**
- **CircuitJS1 Desktop Mod (disable GPU)** — uses software rendering

It can also be launched from a terminal:

```bash
circuitjs1-desktop-mod
```

## Build files

- `scripts/package-deb.sh` — package build script.
- `source/circuitjs1-1.3.2-source.tar.gz` — pinned source archive.
