#!/usr/bin/env bash
# Stage and build a custom arm64 Debian 12 bookworm .deb from an already built binary.
# Runs inside the arm64 Debian 12 bookworm container.
# Required env:
#   VERSION  (e.g. 1.5.1)
# Optional env:
#   DEB_REV     (default: 1~bookworm1)
#   RAR_SUPPORT (0 = RAR-free default; 1 = keep UnRAR.txt only if built with RAR)
#   MAINTAINER  (default: Local Maintainer <maintainer@localhost>)
set -Eeuo pipefail

VERSION="${VERSION:?Set VERSION (e.g. 1.5.1)}"
DEB_REV="${DEB_REV:-1~bookworm1}"
VER="${VERSION}-${DEB_REV}"
MAINTAINER="${MAINTAINER:-Local Maintainer <maintainer@localhost>}"
RAR_SUPPORT="${RAR_SUPPORT:-0}"

SRC="/work/src/strata-${VERSION}"
ROOT="/work/stage/strata-${VERSION}"
OUT="/work/out"
BIN="${SRC}/target/aarch64-unknown-linux-gnu/release/strata"

if [ ! -x "${BIN}" ]; then
  echo "ERROR: built binary not found: ${BIN}" >&2
  exit 1
fi
if [ ! -f /work/scripts/changelog ]; then
  echo "ERROR: missing /work/scripts/changelog" >&2
  exit 1
fi

mkdir -p "${OUT}"
rm -rf "${ROOT}"
mkdir -p "${ROOT}/DEBIAN" "${ROOT}/usr/bin" \
  "${ROOT}/usr/share/applications" \
  "${ROOT}/usr/share/icons/hicolor/scalable/apps" \
  "${ROOT}/usr/share/strata/plugins" \
  "${ROOT}/usr/share/doc/strata" \
  "${ROOT}/usr/share/licenses/strata"

install -m 0755 "${BIN}" "${ROOT}/usr/bin/strata"
objcopy --only-keep-debug --compress-debug-sections=zlib "${ROOT}/usr/bin/strata" "${OUT}/strata_${VER}_arm64.debug"
strip --strip-unneeded "${ROOT}/usr/bin/strata"
objcopy --add-gnu-debuglink="${OUT}/strata_${VER}_arm64.debug" "${ROOT}/usr/bin/strata"

install -m 0644 "${SRC}/data/io.github.lgse.Strata.desktop" "${ROOT}/usr/share/applications/io.github.lgse.Strata.desktop"
install -m 0644 "${SRC}/data/icons/scalable/apps/io.github.lgse.Strata.svg" "${ROOT}/usr/share/icons/hicolor/scalable/apps/io.github.lgse.Strata.svg"
install -m 0644 "${SRC}/data/io.github.lgse.Strata.FileManager1.service" "${ROOT}/usr/share/strata/io.github.lgse.Strata.FileManager1.service"
cp -r "${SRC}/data/plugins/." "${ROOT}/usr/share/strata/plugins/"
find "${ROOT}/usr/share/strata/plugins" -type d -exec chmod 0755 {} +
find "${ROOT}/usr/share/strata/plugins" -type f -exec chmod 0644 {} +

install -m 0644 "${SRC}/README.md" "${ROOT}/usr/share/doc/strata/README.md"
install -m 0644 "${SRC}/docs/portal-file-chooser.md" "${ROOT}/usr/share/doc/strata/portal-file-chooser.md"
install -m 0644 "${SRC}/LICENSE" "${ROOT}/usr/share/licenses/strata/LICENSE"
install -m 0644 "${SRC}/THIRD_PARTY_LICENSES.md" "${ROOT}/usr/share/licenses/strata/THIRD_PARTY_LICENSES.md"
cp "${SRC}/data/licenses/"*.txt "${ROOT}/usr/share/licenses/strata/" 2>/dev/null || true

if [ "${RAR_SUPPORT}" = "0" ]; then
  # RAR-free build: do not ship UnRAR.txt
  rm -f "${ROOT}/usr/share/licenses/strata/UnRAR.txt"
fi
if [ -f /work/scripts/copyright ]; then
  install -m 0644 /work/scripts/copyright "${ROOT}/usr/share/doc/strata/copyright"
fi
gzip -9nc /work/scripts/changelog > "${ROOT}/usr/share/doc/strata/changelog.Debian.gz"

# Compute exact ELF dependencies against bookworm's own libraries.
rm -rf /work/dpkg-shlibdeps-tmp
mkdir -p /work/dpkg-shlibdeps-tmp/debian
cat > /work/dpkg-shlibdeps-tmp/debian/control <<CTRL
Source: strata
Section: utils
Priority: optional
Maintainer: ${MAINTAINER}
Build-Depends: debhelper-compat (= 13)
Standards-Version: 4.6.2
Rules-Requires-Root: no

Package: strata
Architecture: arm64
Description: Fast, keyboard-first file manager for Linux
CTRL
cp /work/scripts/changelog /work/dpkg-shlibdeps-tmp/debian/changelog
SHLIB_DEPS="$(cd /work/dpkg-shlibdeps-tmp && dpkg-shlibdeps -O "${ROOT}/usr/bin/strata" 2>/dev/null | sed -n 's/^shlibs:Depends=//p')"
if [ -z "${SHLIB_DEPS}" ]; then
  echo "ERROR: dpkg-shlibdeps produced no shlibs:Depends" >&2
  exit 1
fi
echo "SHLIB_DEPS=${SHLIB_DEPS}"

INSTALLED_SIZE="$(du -sk "${ROOT}" | awk '{print $1}')"

mkdir -p "${ROOT}/DEBIAN"
cat > "${ROOT}/DEBIAN/control" <<EOF
Package: strata
Version: ${VER}
Architecture: arm64
Maintainer: ${MAINTAINER}
Installed-Size: ${INSTALLED_SIZE}
Section: utils
Priority: optional
Homepage: https://github.com/lgse/strata
Depends: ${SHLIB_DEPS}, bubblewrap, gvfs, hicolor-icon-theme, xdg-utils, fontconfig
Recommends: ffmpeg, ffmpegthumbnailer, gvfs-backends, imagemagick, libraw20, dcraw, libgtk-4-1, libgtksourceview-5-0, gstreamer1.0-libav, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good, gstreamer1.0-gtk3, libpoppler-glib8, libpulse0, libvulkan1, mesa-vulkan-drivers
Suggests: desktop-file-utils, squashfs-tools, xdg-desktop-portal, xdg-desktop-portal-gtk
Description: Fast, keyboard-first file manager for Linux
 Strata offers column, list, and icon views, previews and thumbnails
 rendered in a sandbox, archives, remote locations, and file operations
 that stay responsive on large directories.
EOF

(cd "${ROOT}" && find usr -type f -exec md5sum {} + > DEBIAN/md5sums)
chmod 0755 "${ROOT}/DEBIAN"
chmod 0644 "${ROOT}/DEBIAN/control" "${ROOT}/DEBIAN/md5sums"

dpkg-deb --build --root-owner-group "${ROOT}" "${OUT}/strata_${VER}_arm64.deb"
(cd "${OUT}" && sha256sum "strata_${VER}_arm64.deb" > "strata_${VER}_arm64.deb.sha256")
(cd "${OUT}" && sha256sum "strata_${VER}_arm64.debug" > "strata_${VER}_arm64.debug.sha256")
echo "STAGE_AND_DEB_OK ${VER}"
