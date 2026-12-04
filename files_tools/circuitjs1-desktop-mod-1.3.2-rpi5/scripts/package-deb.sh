#!/bin/bash
#
# Build the arm64 Debian package for CircuitJS1 Desktop Mod 1.3.2.
#
# Run inside the Debian 12 arm64 build container.  The script expects:
#   $WORKDIR/src/target/site   - GWT output from `mvn clean install`
#   $WORKDIR/nwjs              - extracted NW.js 0.119.2 Linux arm64 runtime
#
# It is intentionally self-contained; no debhelper is required.
set -euo pipefail

WORKDIR=${WORKDIR:-/work}
SRC_DIR=${SRC_DIR:-$WORKDIR/src}
NWJS_DIR=${NWJS_DIR:-$WORKDIR/nwjs}
OUT_DIR=${OUT_DIR:-$WORKDIR/out}
APP_DIR=$SRC_DIR/target/site
PKG=circuitjs1-desktop-mod
VERSION=1.3.2-1
ARCH=arm64
APP_INSTALL=/usr/lib/$PKG

if [ ! -f "$APP_DIR/circuitjs1/circuitjs1.nocache.js" ]; then
    echo "error: GWT output not found at $APP_DIR/circuitjs1" >&2
    echo "run: mvn -B -DskipTests -Dgwt.compiler.localWorkers=2 clean install" >&2
    exit 1
fi
if [ ! -x "$NWJS_DIR/nw" ]; then
    echo "error: NW.js runtime not found at $NWJS_DIR/nw" >&2
    exit 1
fi

if ! command -v convert >/dev/null 2>&1; then
    echo "error: ImageMagick convert is required to generate icons" >&2
    exit 1
fi

stage=$(mktemp -d "$WORKDIR/stage.XXXXXX")
cleanup() {
    rm -rf "$stage"
}
trap cleanup EXIT

mkdir -p \
    "$stage$APP_INSTALL" \
    "$stage/usr/bin" \
    "$stage/usr/share/applications" \
    "$stage/usr/share/icons/hicolor/256x256/apps" \
    "$stage/usr/share/icons/hicolor/128x128/apps" \
    "$stage/usr/share/icons/hicolor/64x64/apps" \
    "$stage/usr/share/icons/hicolor/48x48/apps" \
    "$stage/usr/share/pixmaps" \
    "$stage/usr/share/doc/$PKG" \
    "$stage/DEBIAN"

# NW.js runtime.  The upstream modified runtime (0.64.1-mod1) has no Linux
# arm64 build, so use the official NW.js arm64 runtime.  Keep only the
# English Chromium locales; CircuitJS1's own translations are in app/.
cp -a "$NWJS_DIR/." "$stage$APP_INSTALL/"
find "$stage$APP_INSTALL/locales" -maxdepth 1 -type f \
    ! -name 'en-US*' ! -name 'en-GB*' -delete
mkdir -p "$stage$APP_INSTALL/app"
cp -a "$APP_DIR/." "$stage$APP_INSTALL/app/"

install -m 0755 /dev/stdin "$stage/usr/bin/$PKG" <<'LAUNCHER'
#!/bin/sh
set -e
APP_DIR=/usr/lib/circuitjs1-desktop-mod
exec "$APP_DIR/nw" "$@" "$APP_DIR/app"
LAUNCHER

cat > "$stage/usr/share/applications/$PKG.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=CircuitJS1 Desktop Mod
GenericName=Circuit Simulator
Comment=Interactive electronic circuit simulator
Exec=$PKG %U
Icon=$PKG
Terminal=false
Categories=Education;Science;
StartupWMClass=CircuitSimulator
EOF

cat > "$stage/usr/share/applications/$PKG-disable-gpu.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=CircuitJS1 Desktop Mod (disable GPU)
GenericName=Circuit Simulator
Comment=Interactive electronic circuit simulator, software rendering
Exec=$PKG --disable-gpu %U
Icon=$PKG
Terminal=false
Categories=Education;Science;
StartupWMClass=CircuitSimulator
EOF

cp "$APP_DIR/icon.png" "$stage/usr/share/pixmaps/$PKG.png"
for size in 256 128 64 48; do
    convert "$APP_DIR/icon.png" -resize "${size}x${size}" \
        -gravity center -background none -extent "${size}x${size}" \
        "$stage/usr/share/icons/hicolor/${size}x${size}/apps/$PKG.png"
done

cp "$SRC_DIR/LICENSE" "$stage/usr/share/doc/$PKG/LICENSE"
cp "$SRC_DIR/README.md" "$stage/usr/share/doc/$PKG/README.md"
if [ -f "$NWJS_DIR/credits.html" ]; then
    cp "$NWJS_DIR/credits.html" "$stage/usr/share/doc/$PKG/NWJS-credits.html"
fi
if [ -f "$WORKDIR/NWJS-LICENSE" ]; then
    cp "$WORKDIR/NWJS-LICENSE" "$stage/usr/share/doc/$PKG/NWJS-LICENSE"
fi

cat > "$stage/usr/share/doc/$PKG/NOTICE" <<'EOF'
CircuitJS1 Desktop Mod 1.3.2
============================

Application source:
  https://github.com/SEVA77/circuitjs1

Upstream release source:
  https://sourceforge.net/projects/circuitjs1-desktop-mod.mirror/files/1.3.2/

The upstream 1.3.2 Linux release uses the modified NW.js runtime
0.64.1-mod1, which is not published for Linux arm64. This arm64 package uses
the official NW.js 0.119.2 Linux arm64 runtime instead. The application files
are the unmodified GWT build of CircuitJS1 Desktop Mod 1.3.2.

NW.js is distributed under the MIT license (see NWJS-LICENSE). Chromium and
third-party components have their own licenses; see NWJS-credits.html.
EOF

cat > "$stage/usr/share/doc/$PKG/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: CircuitJS1 Desktop Mod
Source: https://github.com/SEVA77/circuitjs1

Files: app/*
Copyright: 2012 Paul Falstad
           2014 Iain Sharp
           2024 Usevalad Khatkevich
License: GPL-2+
 This package is free software; you can redistribute it and/or modify it
 under the terms of the GNU General Public License as published by the Free
 Software Foundation; either version 2 of the License, or (at your option)
 any later version.
 .
 On Debian systems the complete text of the GNU General Public License
 version 2 is in /usr/share/common-licenses/GPL-2.

Files: nw, lib/*, locales/*, *.pak, *.dat, *.bin, swiftshader/*
Copyright: 2011-2019 NW.js Authors
           2011-2019 The Chromium Authors
           2011-2018 Intel Corp
License: MIT and BSD-3-Clause and others
 NW.js is distributed under the MIT license; see NWJS-LICENSE. Chromium and
 third-party components have their own licenses; see NWJS-credits.html.
EOF

cat > "$stage/usr/share/doc/$PKG/changelog" <<'EOF'
circuitjs1-desktop-mod (1.3.2-1) unstable; urgency=medium

  * Initial Debian 12 arm64 package built from CircuitJS1 Desktop Mod 1.3.2
    source, using the official NW.js 0.119.2 Linux arm64 runtime.

 -- Local Build <root@localhost>  Fri, 04 Dec 2026 00:00:00 +0000
EOF

cat > "$stage/DEBIAN/control" <<'EOF'
Package: circuitjs1-desktop-mod
Version: 1.3.2-1
Architecture: arm64
Maintainer: Local Build <root@localhost>
Installed-Size: INSTALLED_SIZE
Depends: libasound2 (>= 1.0.17), libatk1.0-0 (>= 2.32.0), libatomic1 (>= 4.8), libatspi2.0-0 (>= 2.9.90), libc6 (>= 2.34), libcairo2 (>= 1.14.0), libcups2 (>= 1.7.0), libdbus-1-3 (>= 1.9.14), libexpat1 (>= 2.1~beta3), libgbm1 (>= 21.1.0), libgcc-s1 (>= 4.2), libglib2.0-0 (>= 2.49.3), libgtk-3-0, libnspr4 (>= 2:4.9-2~), libnss3 (>= 2:3.31), libpango-1.0-0 (>= 1.14.0), libudev1 (>= 183), libx11-6 (>= 2:1.4.99.1), libxcb1 (>= 1.9.2), libxcomposite1 (>= 1:0.4.5), libxdamage1 (>= 1:1.1), libxext6, libxfixes3, libxkbcommon0 (>= 0.5.0), libxrandr2, libxss1, libxtst6, xdg-utils
Section: electronics
Priority: optional
Homepage: https://github.com/SEVA77/circuitjs1
Description: CircuitJS1 Desktop Mod
 CircuitJS1 is an interactive electronic circuit simulator with schematic
 capture, animation, and a large component library. This package contains
 the desktop build of version 1.3.2 with the official NW.js arm64 runtime.
EOF

installed_size=$(du -sk "$stage" | cut -f1)
sed -i "s/INSTALLED_SIZE/$installed_size/" "$stage/DEBIAN/control"

# Debian metadata checksums.
(
    cd "$stage"
    find . -path ./DEBIAN -prune -o -type f -print0 |
        xargs -0 md5sum | sed 's| \./| |' > DEBIAN/md5sums
)

mkdir -p "$OUT_DIR"
deb="$OUT_DIR/${PKG}_${VERSION}_${ARCH}.deb"
rm -f "$deb"
dpkg-deb --root-owner-group -Zxz -z6 --build "$stage" "$deb"
sha256sum "$deb"
ls -lh "$deb"
