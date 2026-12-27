# Proxmox Build Workflow — Future Strata Releases for Raspberry Pi 5

This workflow documents how we compile future releases of [`lgse/strata`](https://github.com/lgse/strata) into an `arm64` `.deb` package compatible with **Raspberry Pi 5 on Debian 12 bookworm (`glibc 2.36`)** using a **Proxmox x86_64 LXC build host**.

Upstream release binaries target newer glibc (observed `GLIBC_2.39` on Ubuntu 24.04), which fails on Debian 12 bookworm. Compiling inside our persistent arm64 `debian:12` Docker container ensures symbols stay at or below `GLIBC_2.36` (observed `GLIBC_2.35` on 1.5.1).

---

## 1. Architecture and Persistent Infrastructure

| Component | Host / Name | Specs & Role | Key Paths |
| --- | --- | --- | --- |
| Build host | `<proxmox-host>` | Proxmox LXC (x86_64, 10 cores, Ubuntu 22.04 LTS, Docker, 14 GiB RAM + 512 MiB swap, `swapon` blocked inside LXC) | `${BUILD_WORK_DIR}` (default `/srv/builds/strata`) |
| Build container | `strata-bookworm-arm64` | `debian:12` (`linux/arm64/v8`, Debian 12 bookworm, `glibc 2.36-9+deb12u15`) running under `qemu-aarch64` binfmt | `/work` (bind-mounted from `${BUILD_WORK_DIR}`) |
| Optional archive | `<archive-mount>` (optional) | External/NAS directory for long-term copies of `.deb`, `.debug`, checksums, and build logs | `${ARCHIVE_DIR}` (e.g. `/mnt/archive/strata`) |
| Target device | Raspberry Pi 5 | aarch64, Debian 12 bookworm (`glibc 2.36`), XFCE/xrdp or local desktop | `files_tools/strata/` |

Reusable parameterized scripts live in [../workflow/](../workflow/):

- [proxmox-bootstrap-bookworm.sh](../workflow/proxmox-bootstrap-bookworm.sh) — idempotently verifies binfmt, creates/starts `strata-bookworm-arm64`, and installs Debian 12 arm64 build dependencies.
- [install-rust.sh](../workflow/install-rust.sh) — verifies and installs a prebuilt `aarch64-unknown-linux-gnu` Rust tarball into `/usr/local`.
- [build-strata.sh](../workflow/build-strata.sh) — compiles `strata` with `--no-default-features`, thin LTO, `STRATA_UPDATER=disabled`, and release stamp metadata.
- [stage-and-deb.sh](../workflow/stage-and-deb.sh) — splits separate compressed `.debug` symbols, computes `dpkg-shlibdeps`, generates `DEBIAN/control` (with `Installed-Size`), and creates the `.deb`.
- [verify-deb.sh](../workflow/verify-deb.sh) — validates `.deb` structure, ELF headers, max `GLIBC_*` version (`<= 2.36`), `.desktop`, `--version`, no QA/Rune dev strings, all plugins (`--check-plugin`), and `lintian`.
- [publish-artifacts.sh](../workflow/publish-artifacts.sh) — creates `SHA256SUMS` and `build-info.json`, then copies deliverables and logs to the NAS.

> **Note:** Deploy the parameterized scripts from [../workflow/](../workflow/) (and [../debian/](../debian/)) into `${BUILD_WORK_DIR}/scripts/` on your build host before starting a new release build.

---

## 2. Release Parameters

Define these variables before starting a new release build (example shown for hypothetical `1.5.2`):

| Variable | Example (`1.5.2`) | Notes |
| --- | --- | --- |
| `VERSION` | `1.5.2` | Upstream crate/tarball version (`strata-<VERSION>`) |
| `TAG` | `v1.5.2` | Upstream Git tag |
| `COMMIT` | `<40-char SHA>` | Exact commit SHA that `refs/tags/${TAG}` points to (`STRATA_BUILD_COMMIT`) |
| `RUST_VERSION` | `1.99.1` | Read `rust-version` from extracted `Cargo.toml`; upgrade toolchain only if changed |
| `BUILD_KIND` | `stable` | `stable`, `alpha`, `beta`, `rc`, or `nightly` |
| `DEB_REV` | `1~bookworm1` | Local Debian revision suffix (`~bookworm1` sorts before native Debian revisions) |
| `DEB_VERSION` | `${VERSION}-${DEB_REV}` | Final `.deb` version string |
| `CARGO_JOBS` | `4` | Parallel build jobs (`4` works cleanly in 14 GiB RAM with thin LTO) |

---

## 3. Step-by-Step Build Procedure

### Step 0 — Preflight and Deploy Parameterized Scripts

From your workstation or Raspberry Pi 5, verify SSH access to your Proxmox build host, check disk space, and sync the parameterized `workflow/*.sh` scripts and `debian/` metadata into `${BUILD_WORK_DIR}/scripts/` (default `/srv/builds/strata/scripts/`):

```bash
export BUILD_HOST=<proxmox-host>
export BUILD_WORK_DIR=/srv/builds/strata

ssh "${BUILD_HOST}" "uname -m && free -h && df -h / && mkdir -p ${BUILD_WORK_DIR}/scripts"
scp workflow/*.sh debian/changelog debian/copyright "${BUILD_HOST}:${BUILD_WORK_DIR}/scripts/"
ssh "${BUILD_HOST}" "chmod +x ${BUILD_WORK_DIR}/scripts/*.sh"
```

> Watch rootfs free space on the build host. Each Rust `target/` tree is ~4.6 GiB; remove older `${BUILD_WORK_DIR}/src/strata-<old>/target` directories once archived if space is tight.

### Step 1 — Ensure Container and Debian 12 Dependencies Are Ready

If `strata-bookworm-arm64` is already running and provisioned, start it and do a quick check; otherwise run the bootstrap script (safe and idempotent):

```bash
ssh "${BUILD_HOST}" 'WORK_HOST_DIR=/srv/builds/strata bash -s' < workflow/proxmox-bootstrap-bookworm.sh
```

This guarantees:
- `/proc/sys/fs/binfmt_misc/qemu-aarch64` is active
- `strata-bookworm-arm64` (`debian:12`, arm64) is running with `${BUILD_WORK_DIR}:/work`
- Bookworm build packages are installed (`build-essential`, `debhelper`, `dpkg-dev`, `desktop-file-utils`, `lintian`, `libcairo2-dev`, `libfontconfig1-dev`, `libgdk-pixbuf-2.0-dev`, `libglib2.0-dev`, `libpango1.0-dev`, `libxkbcommon-dev`, `libwayland-dev`, etc.)

### Step 2 — Resolve Tag Commit and Fetch Upstream Source

On your build host, resolve the tag's commit SHA from GitHub, download the source tarball, record its SHA256, and extract into `${BUILD_WORK_DIR}/src/strata-${VERSION}`:

```bash
ssh "${BUILD_HOST}" 'bash -s' <<'REMOTE'
set -euo pipefail
export VERSION=1.5.2
export TAG="v${VERSION}"

# Resolve the annotated/lightweight tag target commit cleanly:
COMMIT="$(git ls-remote --tags https://github.com/lgse/strata.git "refs/tags/${TAG}^{}" "refs/tags/${TAG}" | awk 'NR==1{sha=$1} /\^\{\}$/{sha=$1} END{print sha}')"
echo "Resolved ${TAG} -> COMMIT=${COMMIT}"
test -n "${COMMIT}"

mkdir -p /srv/builds/strata/downloads /srv/builds/strata/src
cd /srv/builds/strata/downloads
curl -fL --retry 3 -o "strata-${TAG}.tar.gz" \
  "https://codeload.github.com/lgse/strata/tar.gz/refs/tags/${TAG}"
sha256sum "strata-${TAG}.tar.gz" > "strata-${TAG}.tar.gz.sha256"

rm -rf "/srv/builds/strata/src/strata-${VERSION}"
tar -xzf "strata-${TAG}.tar.gz" -C /srv/builds/strata/src

grep -nE '^(name|version|rust-version) =' "/srv/builds/strata/src/strata-${VERSION}/Cargo.toml" | head -10
REMOTE
```

Check `rust-version` from the printed `Cargo.toml` output!

### Step 3 — Verify or Update the Prebuilt Rust Toolchain

Check whether the currently installed `/usr/local/bin/rustc` already matches `rust-version` in `Cargo.toml`.

```bash
ssh "${BUILD_HOST}" 'docker exec strata-bookworm-arm64 /usr/local/bin/rustc --version'
```

If upstream bumped `rust-version`, download the matching official aarch64 tarball and run `/work/scripts/install-rust.sh` (using a prebuilt tarball avoids `rustup` overhead under QEMU):

```bash
ssh "${BUILD_HOST}" 'bash -s' <<'REMOTE'
set -euo pipefail
export RUST_VERSION=1.99.1   # update to match Cargo.toml rust-version
TARBALL="rust-${RUST_VERSION}-aarch64-unknown-linux-gnu.tar.xz"

cd /srv/builds/strata/downloads
curl -fL --retry 3 -o "${TARBALL}" "https://static.rust-lang.org/dist/${TARBALL}"
curl -fL --retry 3 -o "${TARBALL}.sha256" "https://static.rust-lang.org/dist/${TARBALL}.sha256"
sha256sum -c "${TARBALL}.sha256"

docker exec -e RUST_VERSION="${RUST_VERSION}" strata-bookworm-arm64 /work/scripts/install-rust.sh
REMOTE
```

### Step 4 — Update Debian Changelog and Build Configuration Check

Prepend a new entry to `/srv/builds/strata/scripts/changelog` matching `${VERSION}-${DEB_REV}` (keeping older entries below if desired, or keeping `copyright` alongside it). Example:

```bash
ssh "${BUILD_HOST}" 'bash -s' <<'REMOTE'
set -euo pipefail
VERSION=1.5.2
DEB_REV=1~bookworm1
COMMIT="<40-CHAR-COMMIT-SHA>"
DATE_RFC2822="$(date -R)"

TMP="$(mktemp)"
cat > "${TMP}" <<EOF
strata (${VERSION}-${DEB_REV}) bookworm; urgency=medium

  * Package Strata ${VERSION} for Debian 12 bookworm arm64 (Raspberry Pi 5).
  * Build from upstream tag v${VERSION} (commit ${COMMIT}).
  * Built against Debian 12 glibc 2.36 inside arm64 debian:12 container.
  * RAR extraction omitted (--no-default-features, matching upstream Fedora COPR).
  * In-app updater disabled (STRATA_UPDATER=disabled).

 -- Local Maintainer <maintainer@localhost>  ${DATE_RFC2822}

EOF
cat /srv/builds/strata/scripts/changelog >> "${TMP}"
mv "${TMP}" /srv/builds/strata/scripts/changelog
REMOTE
```

Also quickly inspect upstream `docs/packaging.md`, `Cargo.toml`, and `crates/strata-desktop/build.rs` in the new source directory to confirm no new required `STRATA_*` build variables or Linux system libraries were introduced.

### Step 5 — Fetch Crates and Run the Release Build

Pre-fetch crates with `--locked`, then launch `build-strata.sh` detached inside `strata-bookworm-arm64` so SSH disconnects do not interrupt the ~2.5 hour QEMU build:

```bash
ssh "${BUILD_HOST}" 'bash -s' <<'REMOTE'
set -euo pipefail
VERSION=1.5.2
TAG="v${VERSION}"
COMMIT="<40-CHAR-COMMIT-SHA>"

docker exec -w "/work/src/strata-${VERSION}" strata-bookworm-arm64 \
  /usr/local/bin/cargo fetch --locked > "/srv/builds/strata/logs/fetch-${VERSION}.log" 2>&1

docker exec -d \
  -e VERSION="${VERSION}" \
  -e TAG="${TAG}" \
  -e COMMIT="${COMMIT}" \
  -e BUILD_KIND=stable \
  -e CARGO_JOBS=4 \
  strata-bookworm-arm64 /work/scripts/build-strata.sh
REMOTE
```

Why our build flags matter (documented in [../patches/rpi5-build-configuration.md](../patches/rpi5-build-configuration.md)):
- `CARGO_PROFILE_RELEASE_LTO=thin` + `CARGO_PROFILE_RELEASE_CODEGEN_UNITS=4`: avoids the ~15 GB fat-LTO link OOM on a 14 GiB RAM host with `swapon` blocked.
- `CARGO_PROFILE_RELEASE_DEBUG=line-tables-only`: produces useful separate `.debug` info while bounding disk and memory usage.
- `--no-default-features`: omits proprietary UnRAR (matches upstream Fedora COPR).
- `STRATA_UPDATER=disabled` + `STRATA_INTEGRATIONS=runtime`: `dpkg` owns `/usr/bin/strata`; FileManager1 service remains an inactive template in `/usr/share/strata/`.

Monitor progress until `/srv/builds/strata/logs/build-${VERSION}.exit` appears (`0` means success):

```bash
ssh "${BUILD_HOST}" 'tail -n 30 /srv/builds/strata/logs/build-1.5.2.log; echo "--- exit ---"; cat /srv/builds/strata/logs/build-1.5.2.exit 2>/dev/null || echo STILL_RUNNING'
```

> **Resuming after a container or LXC restart:** Start `strata-bookworm-arm64` (`docker start strata-bookworm-arm64`) and re-run the same `docker exec -d ... /work/scripts/build-strata.sh` command. Cargo resumes incrementally from `/work/src/strata-${VERSION}/target/`.

### Step 6 — Stage, Split Debug Symbols, and Build `.deb`

```bash
ssh "${BUILD_HOST}" 'docker exec -e VERSION=1.5.2 -e DEB_REV=1~bookworm1 strata-bookworm-arm64 /work/scripts/stage-and-deb.sh'
```

This creates `/srv/builds/strata/out/strata_1.5.2-1~bookworm1_arm64.deb`, `/srv/builds/strata/out/strata_1.5.2-1~bookworm1_arm64.debug`, and their `.sha256` files.

### Step 7 — Verify ABI, Package Metadata, and Plugins

```bash
ssh "${BUILD_HOST}" 'docker exec -e VERSION=1.5.2 -e DEB_REV=1~bookworm1 strata-bookworm-arm64 /work/scripts/verify-deb.sh'
```

Confirm in the output:
- `ELF 64-bit LSB pie executable, ARM aarch64`
- No `RPATH`/`RUNPATH`
- `GLIBC_CHECK_OK` (max required `GLIBC_*` version `<= GLIBC_2.36`)
- `desktop-file-validate` exits 0
- `strata --version` prints `strata ${VERSION}`
- `STRINGS_OK` (no `--qa` or `--rune` test harnesses accidentally compiled in)
- All plugins under `/usr/share/strata/plugins/*` print `: ok`
- No unexpected `lintian` errors (only the known local Maintainer `localhost` domain and embedded `libyaml` tags)

### Step 8 — Publish Metadata and Copy to Raspberry Pi 5

Run `publish-artifacts.sh` on the build host to generate `SHA256SUMS` and `build-info.json` (pass `ARCHIVE_DIR=/path/to/archive` if you also mirror to external/NAS storage):

```bash
ssh "${BUILD_HOST}" 'WORK_HOST_DIR=/srv/builds/strata VERSION=1.5.2 TAG=v1.5.2 COMMIT=<40-CHAR-COMMIT-SHA> RUST_VERSION=1.99.1 /srv/builds/strata/scripts/publish-artifacts.sh'
```

Pull the verified outputs onto your Raspberry Pi 5:

```bash
scp "${BUILD_HOST}:/srv/builds/strata/out/strata_1.5.2-1~bookworm1_arm64.deb" \
    "${BUILD_HOST}:/srv/builds/strata/out/strata_1.5.2-1~bookworm1_arm64.deb.sha256" \
    "${BUILD_HOST}:/srv/builds/strata/out/build-info.json" .
sha256sum -c strata_1.5.2-1~bookworm1_arm64.deb.sha256
```

### Step 9 — Install and Smoke-Test on Raspberry Pi 5

```bash
DEB="strata_1.5.2-1~bookworm1_arm64.deb"

apt-get install -s "./${DEB}"
sudo apt-get install -y "./${DEB}"

dpkg -s strata | grep -E '^(Package|Status|Version|Architecture|Installed-Size):'
/usr/bin/strata --version
ldd /usr/bin/strata | grep 'not found' && echo MISSING_LIBS || echo NO_MISSING_LIBS
desktop-file-validate /usr/share/applications/io.github.lgse.Strata.desktop
for p in /usr/share/strata/plugins/*; do /usr/bin/strata --check-plugin "$p"; done
```

Verify GUI launch via the xrdp wrapper (`~/.local/bin/strata`, documented in [RPI5_LAUNCH_ENVIRONMENT.md](RPI5_LAUNCH_ENVIRONMENT.md)):

```sh
RUNE_GPU_LOG=1 strata 2>/tmp/strata-verify.log &
sleep 3
grep -E 'rune: (no GPU|the GPU is software|window presented)' /tmp/strata-verify.log
```

(Remember to confirm the window renders cleanly and clean up `/tmp/strata-verify.log`.)

---

## 4. Troubleshooting & Fallbacks

| Issue | Mitigation |
| --- | --- |
| **OOM during release link** | Verify `CARGO_PROFILE_RELEASE_LTO=thin` and `CARGO_PROFILE_RELEASE_CODEGEN_UNITS=4`. Lower `CARGO_JOBS=2` if needed, or temporarily stop other memory-heavy containers on the build host. Last-resort fallback: build inside an arm64 Debian 12 environment on a host with higher RAM/swap or native `aarch64` hardware (never build against Ubuntu 24.04 glibc 2.39). |
| **Slow QEMU build (> 3 h)** | Expected for cold `wgpu` + `v8`/Luau/`mlua` C/C++ crates under `qemu-aarch64`. Avoid `cargo clean` unless changing toolchain/flags. Keep `CARGO_PROFILE_RELEASE_DEBUG=line-tables-only`. |
| **Upstream adds a new Linux library dependency** | Look for linker `pkg-config` errors in `build-${VERSION}.log`, add the corresponding `-dev` package in [proxmox-bootstrap-bookworm.sh](../workflow/proxmox-bootstrap-bookworm.sh) and `strata-bookworm-arm64`, then rerun `build-strata.sh` (`dpkg-shlibdeps` will automatically pick up the runtime `.so` dependency in `DEBIAN/control`). |
| **Disk space warning on build host (`/`)** | Check `du -sh /srv/builds/strata/src/*/target`. Delete `target/` from older already-packaged releases after archiving `.deb` and `.debug`. |
| **Black window on xrdp after upgrade** | Re-check that `~/.local/bin/strata` precedes `/usr/bin/strata` in `PATH` and `xdpyinfo` is installed. Upstream fixes (DRI3 auto-detection) may eventually remove the need for `VK_ICD_FILENAMES`/`VK_DRIVER_FILES`; test with and without the wrapper on each major release. |
