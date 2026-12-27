#!/usr/bin/env bash
# Runs inside the arm64 Debian 12 bookworm container.
# Required env:
#   VERSION  (e.g. 1.5.1)
#   TAG      (e.g. v1.5.1)
#   COMMIT   (40-char git rev)
# Optional env:
#   BUILD_KIND    (default: stable; stable|alpha|beta|rc|nightly)
#   CARGO_JOBS    (default: 4)
#   RUST_DIR      (default: /usr/local/bin)
set -Eeuo pipefail

VERSION="${VERSION:?Set VERSION (e.g. 1.5.1)}"
TAG="${TAG:?Set TAG (e.g. v1.5.1)}"
COMMIT="${COMMIT:?Set COMMIT (40-char git rev)}"
BUILD_KIND="${BUILD_KIND:-stable}"
CARGO_JOBS="${CARGO_JOBS:-4}"
RUST_DIR="${RUST_DIR:-/usr/local/bin}"
SRC="/work/src/strata-${VERSION}"
LOG_DIR="/work/logs"
LOG="${LOG_DIR}/build-${VERSION}.log"
EXIT_FILE="${LOG_DIR}/build-${VERSION}.exit"

mkdir -p "${LOG_DIR}"
if [ ! -d "${SRC}" ]; then
  echo "ERROR: source directory not found: ${SRC}" >&2
  exit 1
fi

export PATH="${RUST_DIR}:${PATH}"
export CARGO_BUILD_JOBS="${CARGO_JOBS}"
export CARGO_PROFILE_RELEASE_DEBUG=line-tables-only
export CARGO_PROFILE_RELEASE_LTO=thin
export CARGO_PROFILE_RELEASE_CODEGEN_UNITS=4
export STRATA_UPDATER=disabled
export STRATA_INTEGRATIONS="${STRATA_INTEGRATIONS:-runtime}"
export STRATA_BUILD_COMMIT="${COMMIT}"
export STRATA_RELEASE_TAG="${TAG}"
export STRATA_BUILD_KIND="${BUILD_KIND}"

echo "== Build start: $(date -u +%Y-%m-%dT%H:%M:%SZ) =="
echo "VERSION=${VERSION} TAG=${TAG} COMMIT=${COMMIT} BUILD_KIND=${BUILD_KIND}"
echo "SRC=${SRC}"
echo "rustc: $(rustc --version)"
echo "cargo: $(cargo --version)"

cd "${SRC}"
rm -f "${EXIT_FILE}"
set +e
cargo build --release --locked --target aarch64-unknown-linux-gnu --no-default-features >> "${LOG}" 2>&1
rc=$?
set -e
echo "${rc}" > "${EXIT_FILE}"
echo "== Build end: $(date -u +%Y-%m-%dT%H:%M:%SZ) exit=${rc} =="
exit "${rc}"
