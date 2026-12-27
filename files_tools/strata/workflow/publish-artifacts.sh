#!/usr/bin/env bash
# Run on your Proxmox build host. Builds SHA256SUMS and build-info.json from the built artifacts,
# then copies outputs to the NAS backup. Set COPY_TO_RPI5=1 to print the scp reminder.
# Required env:
#   VERSION, TAG, COMMIT, RUST_VERSION
# Optional env:
#   DEB_REV, BUILD_KIND, CARGO_JOBS
#   WORK_HOST_DIR (default: /srv/builds/strata)
#   ARCHIVE_DIR (optional path to mirror artifacts/logs, e.g. /mnt/archive/strata)
#   COPY_TO_RPI5 (default: 0)
set -Eeuo pipefail

VERSION="${VERSION:?Set VERSION}"
TAG="${TAG:?Set TAG}"
COMMIT="${COMMIT:?Set COMMIT}"
RUST_VERSION="${RUST_VERSION:?Set RUST_VERSION}"
DEB_REV="${DEB_REV:-1~bookworm1}"
VER="${VERSION}-${DEB_REV}"
BUILD_KIND="${BUILD_KIND:-stable}"
CARGO_JOBS="${CARGO_JOBS:-4}"
ARCHIVE_DIR="${ARCHIVE_DIR:-}"
WORK="${WORK_HOST_DIR:-/srv/builds/strata}"
OUT="${WORK}/out"
DEB="strata_${VER}_arm64.deb"
DEBUG="strata_${VER}_arm64.debug"
TARBALL="strata-${TAG}.tar.gz"
RUST_TARBALL="rust-${RUST_VERSION}-aarch64-unknown-linux-gnu.tar.xz"

cd "${OUT}"
[ -f "${DEB}" ] || { echo "Missing ${OUT}/${DEB}" >&2; exit 1; }
[ -f "${DEBUG}" ] || { echo "Missing ${OUT}/${DEBUG}" >&2; exit 1; }

sha256sum "${DEB}" > "${DEB}.sha256"
sha256sum "${DEBUG}" > "${DEBUG}.sha256"
sha256sum "${DEB}" "${DEBUG}" > SHA256SUMS
sha256sum -c SHA256SUMS

DEB_SHA="$(awk '{print $1}' "${DEB}.sha256")"
DEB_SIZE="$(stat -c %s "${DEB}")"
DEBUG_SHA="$(awk '{print $1}' "${DEBUG}.sha256")"
DEBUG_SIZE="$(stat -c %s "${DEBUG}")"
SRC_SHA="$(cd "${WORK}/downloads" && sha256sum "${TARBALL}" | awk '{print $1}')"
RUST_SHA="$(cd "${WORK}/downloads" && sha256sum "${RUST_TARBALL}" | awk '{print $1}')"
RUSTC_VER="$(docker exec strata-bookworm-arm64 bash -lc '/usr/local/bin/rustc --version' | tr -d '\r')"
CARGO_VER="$(docker exec strata-bookworm-arm64 bash -lc '/usr/local/bin/cargo --version' | tr -d '\r')"
GLIBC_VER="$(docker exec strata-bookworm-arm64 bash -lc 'ldd --version | head -1' | tr -d '\r')"
GLIBC_MAX="$(docker exec strata-bookworm-arm64 bash -lc "TMP=\$(mktemp -d); dpkg-deb -x /work/out/${DEB} \"\$TMP\"; objdump -T \"\$TMP/usr/bin/strata\" | grep -oE 'GLIBC_[0-9.]+' | sort -Vu | tail -1; rm -rf \"\$TMP\"" | tr -d '\r')"
BUILD_LOG="${WORK}/logs/build-${VERSION}.log"

python3 - "${OUT}/build-info.json" "${VER}" "${TAG}" "${COMMIT}" "${TARBALL}" "${SRC_SHA}" "${RUST_VERSION}" "${RUST_SHA}" "${RUSTC_VER}" "${CARGO_VER}" "${GLIBC_VER}" "${GLIBC_MAX}" "${CARGO_JOBS}" "${BUILD_KIND}" "${BUILD_LOG}" "${DEB}" "${DEB_SIZE}" "${DEB_SHA}" "${DEBUG}" "${DEBUG_SIZE}" "${DEBUG_SHA}" <<'PYJSON'
import json, sys
from pathlib import Path
(
    out_path, ver, tag, commit, tarball, src_sha, rust_version, rust_sha,
    rustc_ver, cargo_ver, glibc_ver, glibc_max, cargo_jobs, build_kind, build_log,
    deb, deb_size, deb_sha, debug, debug_size, debug_sha,
) = sys.argv[1:]
info = {
    "package": "strata",
    "version": ver,
    "architecture": "arm64",
    "source_tag": tag,
    "source_commit": commit,
    "source_tarball": tarball,
    "source_tarball_sha256": src_sha,
    "rust_toolchain": f"rust-{rust_version}-aarch64-unknown-linux-gnu",
    "rust_toolchain_sha256": rust_sha,
    "rustc_version": rustc_ver,
    "cargo_version": cargo_ver,
    "build_container": f"strata-bookworm-arm64 (debian:12 arm64, {glibc_ver})",
    "build_host": "Proxmox LXC (x86_64, qemu-aarch64 binfmt)",
    "build_env": {
        "CARGO_BUILD_JOBS": cargo_jobs,
        "CARGO_PROFILE_RELEASE_DEBUG": "line-tables-only",
        "CARGO_PROFILE_RELEASE_LTO": "thin",
        "CARGO_PROFILE_RELEASE_CODEGEN_UNITS": "4",
        "STRATA_UPDATER": "disabled",
        "STRATA_INTEGRATIONS": "runtime",
        "STRATA_BUILD_COMMIT": commit,
        "STRATA_RELEASE_TAG": tag,
        "STRATA_BUILD_KIND": build_kind,
    },
    "build_command": "cargo build --release --locked --target aarch64-unknown-linux-gnu --no-default-features",
    "build_log": Path(build_log).name,
    "artifact": {
        "deb": deb,
        "deb_size_bytes": int(deb_size),
        "deb_sha256": deb_sha,
        "debug": debug,
        "debug_size_bytes": int(debug_size),
        "debug_sha256": debug_sha,
    },
    "max_glibc_symbol": glibc_max,
    "target_glibc": "2.36",
    "rpi5_install": "Pending verification on raspberry-pi-5",
}
Path(out_path).write_text(json.dumps(info, indent=2) + "\n", encoding="utf-8")
PYJSON

if [ -n "${ARCHIVE_DIR}" ]; then
  mkdir -p "${ARCHIVE_DIR}/out" "${ARCHIVE_DIR}/logs"
  cp -f "${OUT}/${DEB}" "${OUT}/${DEB}.sha256" "${OUT}/${DEBUG}" "${OUT}/${DEBUG}.sha256" \
        "${OUT}/SHA256SUMS" "${OUT}/build-info.json" "${ARCHIVE_DIR}/out/"
  cp -f "${BUILD_LOG}" "${WORK}/scripts/"{changelog,copyright,install-rust.sh,build-strata.sh,stage-and-deb.sh,verify-deb.sh,publish-artifacts.sh} \
        "${ARCHIVE_DIR}/logs/" 2>/dev/null || true
fi

if [ "${COPY_TO_RPI5:-0}" = "1" ]; then
  echo "COPY_TO_RPI5=1 requested. Copy artifacts from the Pi 5 side (rpi5 pulls from NAS or scp):"
  echo "  scp ${OUT}/strata_${VER}_arm64.deb ${OUT}/${DEB}.sha256 ${OUT}/build-info.json <rpi5-host>:<target-dir>/"
fi

echo "PUBLISH_OK ${VER} (out: ${OUT}${ARCHIVE_DIR:+, archive: ${ARCHIVE_DIR}/out})"
