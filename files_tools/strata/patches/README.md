# Strata on Raspberry Pi 5 (Debian 12 bookworm arm64) — Build and Launch Notes

This folder collects the packaging/build configuration and runtime launch workaround we used to build and run **Strata 1.5.1** on a Raspberry Pi 5 (Debian 12 bookworm arm64, glibc 2.36) and share with the upstream author.

## Important: no upstream source patches

**No source patches were applied to `lgse/strata` 1.5.1.** The `v1.5.1` source tree (commit `64c7fa5dd937dcbe34374a829f68a6c195dab8e6`) compiled unmodified inside an arm64 `debian:12` container. The items below are build configuration, Debian packaging notes, and a user-level runtime launch workaround — not source diffs.

| File | What it covers |
| --- | --- |
| [rpi5-build-configuration.md](rpi5-build-configuration.md) | Exact Cargo command, build environment, thin-LTO memory rationale, RAR-free/updater choices, and verified ABI results |
| [debian-bookworm-packaging.md](debian-bookworm-packaging.md) | Debian packaging layout, `dpkg-shlibdeps` dependencies, optional runtime packages, lintian notes |
| [rpi5-xrdp-cpu-fallback.md](rpi5-xrdp-cpu-fallback.md) | Root cause and fix for the black window under xrdp/Xorg without DRI3; tested env vars and upstream suggestions |
| [files/strata-rpi5-xrdp-wrapper.sh](files/strata-rpi5-xrdp-wrapper.sh) | Exact copy of the user-level `~/.local/bin/strata` launcher wrapper installed on the Pi 5 |

## Quick summary for upstream

- Upstream aarch64 release binaries are linked against glibc 2.39 (Ubuntu 24.04) and do not run on Raspberry Pi OS/Debian 12 bookworm (glibc 2.36). Building unmodified source inside an arm64 `debian:12` container yields a binary with max symbol version `GLIBC_2.35`, which runs on the Pi 5.
- Build used `--no-default-features` (no non-free UnRAR, matching upstream Fedora COPR), `STRATA_UPDATER=disabled`, `STRATA_INTEGRATIONS=runtime`, and release metadata env vars. Thin LTO (`lto=thin`, `codegen-units=4`) was needed because fat LTO peaks around 15 GB on a host with 14 GiB RAM and swap disabled.
- On xrdp/Xorg (`DISPLAY=:10`) xorgxrdp exposes no DRI3 extension; Rune's Vulkan path falls back to llvmpipe and renders a black window. Hiding Vulkan ICDs via `VK_ICD_FILENAMES` / `VK_DRIVER_FILES` makes Rune use `CpuPainter` and fixes the display. See [rpi5-xrdp-cpu-fallback.md](rpi5-xrdp-cpu-fallback.md) for suggested automatic detection upstream.
- Reusable build/packaging scripts are in [../workflow/](../workflow/), Debian metadata is in [../debian/](../debian/), and the built `.deb`, checksum, and [../build-info.json](../build-info.json) are in the parent `strata/` directory (the 143 MiB separate `.debug` file is omitted from Git due to GitHub's 100 MiB file limit).
