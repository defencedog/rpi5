# Falkon 26.12.0 with private Qt 6.10.2 runtime for Raspberry Pi 5

ARM64 Debian package of **KDE Falkon 26.12.0**, built for Debian 12 Bookworm /
Raspberry Pi 5 with a private **Qt 6.10.2 / QtWebEngine 6.10.2 (Chromium 134)**
runtime installed under `/opt/falkon-qt6`. Debian's system Qt 6.4.2 packages are
left untouched.

| Item | Value |
| :--- | :--- |
| Package | `falkon` |
| Version | `26.12.0-1~bookworm2` |
| Architecture | `arm64` |
| Target | Raspberry Pi 5, Debian 12 Bookworm (glibc 2.36) |
| Installed size | 396,402 KiB |
| `.deb` size | 110,780,792 bytes (105.7 MiB) |
| SHA-256 | `0662c6b72ad8840e2bb205148db2271aea429293d518ff62ec65f1dfacd5952b` |
| Private runtime | `/opt/falkon-qt6` — Qt 6.10.2 / QtWebEngine 6.10.2, Chromium `134.0.6998.208`, KArchive 6.0.0 |
| Application source | <https://github.com/KDE/falkon> tag `v26.12.0` |

## What this fixes

- `store.falkon.org` Anubis challenge / CHIPS `Partitioned` cookies now work
  (Chromium 134 instead of bookworm's Chromium 102).
- Modern GitHub desktop navigation CSS renders correctly.
- Existing Falkon profiles (`~/.config/falkon`, `~/.local/share/falkon`) are
  preserved across install and use.
- `/usr/bin/falkon` is a wrapper that selects `/opt/falkon-qt6` (including
  private libraries, QML/plugins, QtWebEngine resources/locales and Falkon
  themes) and execs `/opt/falkon-qt6/bin/falkon`; system Qt 6.4.2 is not
  replaced or modified.

## Download and reassemble

GitHub does not allow this 106 MiB `.deb` to be stored as one file, so it is
committed as two split 7z volumes beside the other packages:

```text
files_tools/falkon_26.12.0-1~bookworm2_arm64.deb.7z.001
files_tools/falkon_26.12.0-1~bookworm2_arm64.deb.7z.002
```

Keep both volumes in the same directory and extract the first one:

```bash
cd files_tools
7z x falkon_26.12.0-1~bookworm2_arm64.deb.7z.001
sha256sum falkon_26.12.0-1~bookworm2_arm64.deb
```

Expected SHA-256:

```text
0662c6b72ad8840e2bb205148db2271aea429293d518ff62ec65f1dfacd5952b
```

7-Zip follows the numbered volumes automatically; do not concatenate or
rename the parts. The checksum is also stored in
`files_tools/falkon-26.12.0-qt610-rpi5/falkon-qt610.sha256`.

## Install

```bash
sudo apt install ./falkon_26.12.0-1~bookworm2_arm64.deb
falkon
```

The package installs its private runtime and application files under
`/opt/falkon-qt6` and provides `/usr/bin/falkon` plus the normal desktop entry
and icons. The earlier v1 rollback package (`26.12.0-1~bookworm1`, system Qt
6.4.2) is kept on the Pi in `~/gemini/falkon/out-v1-backup/` and is not part
of this repository.
