#!/usr/bin/env bash
# Install official prebuilt aarch64 Rust toolchain tarball inside the container.
# Usage inside container: RUST_VERSION=1.99.1 /work/scripts/install-rust.sh
set -Eeuo pipefail

RUST_VERSION="${RUST_VERSION:?Set RUST_VERSION (e.g. 1.99.1)}"
TARBALL="rust-${RUST_VERSION}-aarch64-unknown-linux-gnu.tar.xz"
DL="${DOWNLOADS_DIR:-/work/downloads}"
SRC_TAR="${DL}/${TARBALL}"
SUM_FILE="${SRC_TAR}.sha256"

if [ ! -f "${SRC_TAR}" ]; then
  echo "Missing ${SRC_TAR}; download it on the Proxmox host into ${DL}" >&2
  echo "URL: https://static.rust-lang.org/dist/${TARBALL}" >&2
  exit 1
fi

if [ -f "${SUM_FILE}" ]; then
  echo "== Verifying Rust tarball checksum =="
  (cd "${DL}" && sha256sum -c "${TARBALL}.sha256")
else
  echo "WARN: no ${SUM_FILE}; computing observed SHA256 only" >&2
  sha256sum "${SRC_TAR}"
fi

mkdir -p /work/rust-toolchain
cd /work/rust-toolchain
rm -rf "rust-${RUST_VERSION}-aarch64-unknown-linux-gnu"
tar -xf "${SRC_TAR}"
cd "rust-${RUST_VERSION}-aarch64-unknown-linux-gnu"
./install.sh --prefix=/usr/local --components=rustc,cargo,rust-std-aarch64-unknown-linux-gnu

export PATH=/usr/local/bin:${PATH}
rustc --version
cargo --version
echo "RUST_INSTALL_OK (${RUST_VERSION})"
