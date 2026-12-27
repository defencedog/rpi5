# Strata 1.5.1 for Raspberry Pi 5 (Debian 12 Bookworm `arm64`)

Custom Debian 12 Bookworm (`glibc 2.36`) `arm64` build of [`lgse/strata`](https://github.com/lgse/strata) `v1.5.1`, along with launch environment notes for xrdp/X11 sessions, upstream build/packaging documentation, and a reusable Proxmox build workflow for future releases.

Upstream release binaries are built against `glibc 2.39` (Ubuntu 24.04) and cannot run on Raspberry Pi OS / Debian 12 Bookworm (`glibc 2.36`). This package is compiled from **unmodified upstream `v1.5.1` source** (commit `64c7fa5dd937dcbe34374a829f68a6c195dab8e6`) inside an `arm64` `debian:12` container and requires at most `GLIBC_2.35`.

> **Upstream source status:** **Zero upstream source patches were applied.** All customizations here are Cargo release flags (thin LTO to fit 14 GiB RAM without swap, `--no-default-features` RAR-free build, `STRATA_UPDATER=disabled`), Debian packaging metadata, and a user-level launcher wrapper for xrdp displays without DRI3.

---

## Contents

| Path | Description |
| --- | --- |
| [strata_1.5.1-1~bookworm1_arm64.deb](strata_1.5.1-1~bookworm1_arm64.deb) | Tested `arm64` Debian 12 Bookworm package (33 MiB, max symbol `GLIBC_2.35`, RAR-free, updater disabled) |
| [strata_1.5.1-1~bookworm1_arm64.deb.sha256](strata_1.5.1-1~bookworm1_arm64.deb.sha256) | SHA-256 checksum for the `.deb` |
| [build-info.json](build-info.json) | Reproducibility metadata (commit, toolchain, flags, checksums, verification results) |
| [docs/RPI5_LAUNCH_ENVIRONMENT.md](docs/RPI5_LAUNCH_ENVIRONMENT.md) | Environment variables, tested backend matrix, diagnostics, and wrapper for launching Strata on Raspberry Pi 5 under xrdp/Xorg |
| [docs/PROXMOX_BUILD_WORKFLOW.md](docs/PROXMOX_BUILD_WORKFLOW.md) | Step-by-step workflow to compile, verify, and install future Strata releases using a Proxmox `debian:12` `arm64` container |
| [patches/README.md](patches/README.md) | Shareable upstream notes: [build configuration](patches/rpi5-build-configuration.md), [Debian packaging](patches/debian-bookworm-packaging.md), [xrdp CPU fallback analysis](patches/rpi5-xrdp-cpu-fallback.md), and [wrapper script](patches/files/strata-rpi5-xrdp-wrapper.sh) |
| [workflow/](workflow/) | Reusable parameterized build/packaging/verification scripts for future Strata releases |
| [debian/](debian/) | Debian `changelog` and `copyright` files included in the package |

*Note: The separate 143 MiB `.debug` symbol file is omitted from Git because it exceeds GitHub's 100 MiB per-file limit; its SHA-256 is recorded in [build-info.json](build-info.json).*

---

## Install on Raspberry Pi 5

```sh
cd files_tools/strata
sha256sum -c strata_1.5.1-1~bookworm1_arm64.deb.sha256
sudo apt-get install -y ./strata_1.5.1-1~bookworm1_arm64.deb
```

Verify installation and bundled plugins:

```sh
/usr/bin/strata --version
ldd /usr/bin/strata | grep 'not found' || echo "All shared libraries resolved"
for p in /usr/share/strata/plugins/*; do /usr/bin/strata --check-plugin "$p"; done
```

---

## Launch on xrdp / X11 Without DRI3

On local HDMI/Wayland or X11 sessions with DRI3, run `strata` directly.

Over **xrdp/Xorg** (`xorgxrdp`, which lacks the DRI3 extension), Rune's default Vulkan/`llvmpipe` swapchain renders a black window. Hide Vulkan ICDs so Rune falls back cleanly to `CpuPainter`:

```sh
VK_ICD_FILENAMES=/nonexistent/strata-no-vulkan.icd.json VK_DRIVER_FILES=/nonexistent/strata-no-vulkan.icd.json /usr/bin/strata
```

To handle this automatically for both terminal and desktop-menu launches without affecting Wayland or hardware DRI3 sessions, install the wrapper into `~/.local/bin/strata`:

```sh
install -Dm0755 patches/files/strata-rpi5-xrdp-wrapper.sh ~/.local/bin/strata
```

See [docs/RPI5_LAUNCH_ENVIRONMENT.md](docs/RPI5_LAUNCH_ENVIRONMENT.md) for full details and diagnostics (`RUNE_GPU_LOG=1`).

---

## Building Future Releases

Follow [docs/PROXMOX_BUILD_WORKFLOW.md](docs/PROXMOX_BUILD_WORKFLOW.md) using the parameterized scripts under [workflow/](workflow/).
