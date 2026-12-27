# Raspberry Pi 5 / Debian 12 bookworm Build Configuration (Strata 1.5.1)

## Source and environment

- Upstream: `https://github.com/lgse/strata`, tag `v1.5.1`, commit `64c7fa5dd937dcbe34374a829f68a6c195dab8e6`
- Source tarball: `strata-v1.5.1.tar.gz` (SHA256 `40f1f629643d5eb0457b80e2524176f849dcc7de71fc3895bafba0a51bbe3734`)
- Source tree: **unmodified upstream**; no patches were applied.
- Build container: `strata-bookworm-arm64` (`debian:12` arm64, Debian 12 bookworm, glibc 2.36) on an x86_64 Proxmox LXC build host (QEMU aarch64 user-mode emulation via `qemu-aarch64` binfmt)
- Target: Raspberry Pi 5, Debian 12 bookworm arm64, glibc `2.36-9+rpt2+deb12u14`
- Rust toolchain: official `rust-1.99.1-aarch64-unknown-linux-gnu` (SHA256 `a48fb1e853be56ce9b8e2751f5464dbd5e16440cd81e237920f3a5e7e806333e`)
  - `rustc 1.99.1 (58cf8f9c3 2026-10-13)`
  - `cargo 1.99.1 (5f94df478 2026-08-27)`

## Exact build command

```bash
cargo build --release --locked --target aarch64-unknown-linux-gnu --no-default-features
```

## Build environment used

| Variable | Value | Reason |
| --- | --- | --- |
| `CARGO_BUILD_JOBS` | `4` | Bounded parallelism for QEMU/14 GiB host |
| `CARGO_PROFILE_RELEASE_DEBUG` | `line-tables-only` | Keeps useful debuginfo while limiting memory/size |
| `CARGO_PROFILE_RELEASE_LTO` | `thin` | Avoids fat-LTO link OOM on 14 GiB RAM with swap blocked |
| `CARGO_PROFILE_RELEASE_CODEGEN_UNITS` | `4` | Reduces link-time memory with thin LTO |
| `STRATA_UPDATER` | `disabled` | dpkg owns `/usr/bin/strata`; removes in-app updater and Settings → Updates |
| `STRATA_INTEGRATIONS` | `runtime` | Default; package ships inactive FileManager1 template under `/usr/share/strata` |
| `STRATA_BUILD_COMMIT` | `64c7fa5dd937dcbe34374a829f68a6c195dab8e6` | Embedded in binary (`--version`, Diagnostics) |
| `STRATA_RELEASE_TAG` | `v1.5.1` | Stamps release identity (`cfg(strata_release_stamped)`) |
| `STRATA_BUILD_KIND` | `stable` | Release channel; valid values in `build.rs`: `stable`, `alpha`, `beta`, `rc`, `nightly` |

The parameterized build script is [workflow/build-strata.sh](../workflow/build-strata.sh) (1.5.1 invocation shown below):

```bash
cd /work/src/strata-1.5.1
export PATH=/usr/local/bin:$PATH
export CARGO_BUILD_JOBS=4
export CARGO_PROFILE_RELEASE_DEBUG=line-tables-only
export CARGO_PROFILE_RELEASE_LTO=thin
export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=4
export STRATA_UPDATER=disabled
export STRATA_BUILD_COMMIT=64c7fa5dd937dcbe34374a829f68a6c195dab8e6
export STRATA_RELEASE_TAG=v1.5.1
export STRATA_BUILD_KIND=stable
cargo build --release --locked --target aarch64-unknown-linux-gnu --no-default-features
```

`STRATA_INTEGRATIONS=runtime` is the default when unset; the resulting build is recorded with that value in [../build-info.json](../build-info.json).

## Why these choices

### Thin LTO instead of upstream release fat LTO

Upstream `[profile.release]` uses `lto = true` and `codegen-units = 1`; the upstream note says fat-LTO linking peaks near 15 GB, and upstream CI adds 8 GB swap. Our Proxmox LXC has 14 GiB RAM and swap cannot be enabled (`swapon` blocked in the LXC). The initial fat-LTO attempt was aborted; switching to `CARGO_PROFILE_RELEASE_LTO=thin` and `CARGO_PROFILE_RELEASE_CODEGEN_UNITS=4` completed the release build. The final resumed build took **158m 48s** under QEMU (a host LXC reboot at ~05:09 UTC also interrupted the build and Cargo resumed incrementally from its existing `target` cache).

The binary is fully optimized and valid; compared with upstream fat-LTO artifacts it may be slightly larger or slightly slower in some hot paths.

### RAR-free build (`--no-default-features`)

Default features include `unrar_sys` (non-free UnRAR license). Upstream's Fedora COPR build also uses `--no-default-features` to stay policy-clean and excludes `UnRAR.txt`. The Debian package is staged without `UnRAR.txt`; RAR archive extraction is therefore unavailable in this package.

### Updater disabled, runtime integrations

`STRATA_UPDATER=disabled` removes update checks/installs and the Updates settings page; no `/usr/share/strata/install-source.toml` marker is installed (Strata's updater treats that marker as AUR semantics). `STRATA_INTEGRATIONS=runtime` keeps runtime integration installers active and packages only the inactive FileManager1 service template at `/usr/share/strata/io.github.lgse.Strata.FileManager1.service`.

## Build outputs and ABI verification

- Binary: stripped arm64 PIE, 112,601,080 bytes, BuildID `653006044926f04fff221b105241bdc23df3ed09`
- Max required GLIBC symbol version: **`GLIBC_2.35`** (target bookworm glibc is 2.36) — verified with `objdump -T`
- Dynamic section: no `RPATH`/`RUNPATH`; linked libraries resolved from bookworm via `dpkg-shlibdeps`
- Package: `strata_1.5.1-1~bookworm1_arm64.deb`, 34,141,176 bytes, SHA256 `dc3f06cc86f9842ec0cbd4372c3641e8aa81679bf7efb294ad1dc8fe816e8ea5`
- Debug symbols: `strata_1.5.1-1~bookworm1_arm64.debug`, 149,286,440 bytes, SHA256 `5044a30fadf7ea4e425ab5363c2c56e310d5b794447c9839177aced243f3a42b`
- `strata --version` → `strata 1.5.1`; all 5 bundled plugins pass `strata --check-plugin`; `ldd /usr/bin/strata` has no missing libraries.

## Sharing notes

This document has no patch hunks because none were needed. Upstream can reproduce the result by running the build command above in an arm64 Debian 12 container with the listed cargo env overrides and build deps (see [debian-bookworm-packaging.md](debian-bookworm-packaging.md)).
