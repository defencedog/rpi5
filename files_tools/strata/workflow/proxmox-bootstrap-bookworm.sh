#!/usr/bin/env bash
# One-time bootstrap for an arm64 Debian 12 bookworm build container on Proxmox.
# Run on your Proxmox build host via: ssh <proxmox-host> 'bash -s' < workflow/proxmox-bootstrap-bookworm.sh
set -Eeuo pipefail

CONTAINER="${CONTAINER:-strata-bookworm-arm64}"
IMAGE="${IMAGE:-debian:12}"
WORK_HOST_DIR="${WORK_HOST_DIR:-/srv/builds/strata}"

echo "== Host preflight =="
uname -m
free -h | head -2
df -h / "${WORK_HOST_DIR}" 2>/dev/null | tail -2

echo "== Verify binfmt qemu-aarch64 =="
if [ ! -f /proc/sys/fs/binfmt_misc/qemu-aarch64 ]; then
  echo "ERROR: qemu-aarch64 binfmt handler not registered." >&2
  echo "Install with: docker run --privileged --rm tonistiigi/binfmt --install arm64" >&2
  exit 1
fi

echo "== Ensure workspace directories =="
mkdir -p "${WORK_HOST_DIR}"/{downloads,src,out,logs,stage,scripts,rust-toolchain}

if docker ps -a --format '{{.Names}}' | grep -qx "${CONTAINER}"; then
  echo "== Starting existing container ${CONTAINER} =="
  docker start "${CONTAINER}" >/dev/null || true
else
  echo "== Pulling ${IMAGE} and creating ${CONTAINER} =="
  docker pull --platform linux/arm64 "${IMAGE}"
  docker run -d \
    --name "${CONTAINER}" \
    --platform linux/arm64 \
    -v "${WORK_HOST_DIR}:/work" \
    -w /work \
    "${IMAGE}" \
    sleep infinity
fi

echo "== Container probe =="
docker exec "${CONTAINER}" bash -lc '
  set -e
  uname -m
  grep -E "^(PRETTY_NAME|VERSION)=" /etc/os-release
  ldd --version | head -1
'

echo "== Install Debian 12 arm64 build dependencies (idempotent) =="
docker exec "${CONTAINER}" bash -lc '
  set -e
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y --no-install-recommends \
    build-essential gcc g++ pkg-config git curl ca-certificates \
    dpkg-dev debhelper fakeroot xz-utils file lintian desktop-file-utils \
    libcairo2-dev libfontconfig1-dev libgdk-pixbuf-2.0-dev libglib2.0-dev \
    libpango1.0-dev libxkbcommon-dev libwayland-dev
'

echo "== pkg-config probe =="
docker exec "${CONTAINER}" bash -lc '
  pkg-config --modversion cairo cairo-gobject fontconfig gdk-pixbuf-2.0 gio-unix-2.0 glib-2.0 pango xkbcommon wayland-client
'

echo "BOOTSTRAP_OK (${CONTAINER})"
