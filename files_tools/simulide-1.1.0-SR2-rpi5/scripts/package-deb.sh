#!/bin/bash
#
# Build the arm64 Debian package for SimulIDE 1.1.0-SR2.
#
# Run inside the Debian 12 arm64 build container.  The script expects:
#   $WORKDIR/src/build_XX/executables/SimulIDE_1.1.0-SR2
#
# It is intentionally self-contained; no debhelper is required.
set -euo pipefail

WORKDIR=${WORKDIR:-/work}
SRC_DIR=${SRC_DIR:-$WORKDIR/src}
APP_SRC=${APP_SRC:-$SRC_DIR/build_XX/executables/SimulIDE_1.1.0-SR2}
OUT_DIR=${OUT_DIR:-$WORKDIR/out}
PKG=simulide
VERSION=1.1.0-SR2-1
ARCH=arm64
APPDIR=/usr/lib/simulide

if [ ! -x "$APP_SRC/simulide" ]; then
    echo "error: SimulIDE executable not found at $APP_SRC/simulide" >&2
    exit 1
fi
if [ ! -d "$APP_SRC/data" ] || [ ! -d "$APP_SRC/examples" ]; then
    echo "error: SimulIDE data/examples not found in $APP_SRC" >&2
    exit 1
fi
if ! command -v convert >/dev/null 2>&1; then
    echo "error: ImageMagick convert is required to generate icons" >&2
    exit 1
fi

stage=$(mktemp -d "$WORKDIR/stage.XXXXXX")
chmod 0755 "$stage"
cleanup() {
    rm -rf "$stage"
}
trap cleanup EXIT

mkdir -p \
    "$stage$APPDIR" \
    "$stage/usr/bin" \
    "$stage/usr/share/applications" \
    "$stage/usr/share/icons/hicolor/256x256/apps" \
    "$stage/usr/share/icons/hicolor/128x128/apps" \
    "$stage/usr/share/icons/hicolor/64x64/apps" \
    "$stage/usr/share/icons/hicolor/48x48/apps" \
    "$stage/usr/share/pixmaps" \
    "$stage/usr/share/metainfo" \
    "$stage/usr/share/doc/$PKG" \
    "$stage/DEBIAN"

install -m 0755 "$APP_SRC/simulide" "$stage$APPDIR/simulide"
if command -v strip >/dev/null 2>&1; then
    strip --strip-unneeded "$stage$APPDIR/simulide"
fi
cp -a "$APP_SRC/data" "$stage$APPDIR/data"
cp -a "$APP_SRC/examples" "$stage$APPDIR/examples"

cat > "$stage/usr/bin/$PKG" <<'LAUNCHER'
#!/bin/sh
set -e
exec /usr/lib/simulide/simulide "$@"
LAUNCHER
chmod 0755 "$stage/usr/bin/$PKG"

cat > "$stage/usr/share/applications/com.simulide.simulide.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=SimulIDE
GenericName=Electronic Circuit Simulator
Comment=Real-time electronic circuit simulator
Exec=$PKG %F
TryExec=$PKG
Icon=$PKG
Terminal=false
Categories=Education;Electronics;
Keywords=electronics;circuit;simulator;arduino;avr;pic;
StartupWMClass=simulide
EOF

cp "$SRC_DIR/resources/icons/simulide.png" "$stage/usr/share/pixmaps/$PKG.png"
for size in 256 128 64 48; do
    convert "$SRC_DIR/resources/icons/simulide.png" -resize "${size}x${size}" \
        -gravity center -background none -extent "${size}x${size}" \
        "$stage/usr/share/icons/hicolor/${size}x${size}/apps/$PKG.png"
done

# Use the upstream AppStream metadata, but correct its project license:
# the repository is AGPL-3.0 while the metadata still says GPL-3.0.
install -m 0644 "$SRC_DIR/resources/com.simulide.simulide.metainfo.xml" \
    "$stage/usr/share/metainfo/com.simulide.simulide.metainfo.xml"
sed -i 's|<project_license>GPL-3.0</project_license>|<project_license>AGPL-3.0</project_license>|' \
    "$stage/usr/share/metainfo/com.simulide.simulide.metainfo.xml"

cp "$SRC_DIR/COPYING" "$stage/usr/share/doc/$PKG/COPYING"
cp "$SRC_DIR/copyright.txt" "$stage/usr/share/doc/$PKG/copyright.txt"
cp "$SRC_DIR/README.md" "$stage/usr/share/doc/$PKG/README.md"

cat > "$stage/usr/share/doc/$PKG/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: SimulIDE
Source: https://github.com/Arcachofo/SimuliDE_110

Files: *
Copyright: 2012-2026 Santiago González and contributors
License: AGPL-3.0+
 This program is free software: you can redistribute it and/or modify it
 under the terms of the GNU Affero General Public License as published by
 the Free Software Foundation, either version 3 of the License, or (at your
 option) any later version.
 .
 A copy of the GNU Affero General Public License version 3 is installed in
 /usr/share/doc/simulide/COPYING. On Debian systems the complete text of the
 GNU General Public License version 3 is in
 /usr/share/common-licenses/GPL-3.
Comment: Files authored by Santiago González are released under AGPL-3.0+.
 Files contributed by other authors are released under GPL-3.0+ according
 to the upstream copyright.txt file.
EOF

cat > "$stage/usr/share/doc/$PKG/changelog" <<'EOF'
simulide (1.1.0-SR2-1) unstable; urgency=medium

  * Initial Debian 12 arm64 package built from SimulIDE 1.1.0-SR2
    (GitHub commit b169436c472515818fece8d9eb44b24814b20e75).
  * Disabled the bundled AngelScript x86 JIT on non-x86 architectures;
    the script interpreter is used instead.
  * Added the upstream AngelScript AArch64 native system-call implementation
    so scripted components link and run on arm64.

 -- Local Build <root@localhost>  Fri, 04 Dec 2026 00:00:00 +0000
EOF
gzip -9n "$stage/usr/share/doc/$PKG/changelog"

cat > "$stage/usr/share/doc/$PKG/BUILD-INFO" <<'EOF'
SimulIDE 1.1.0-SR2 arm64 build
==============================

Upstream: https://github.com/Arcachofo/SimuliDE_110
Commit:   b169436c472515818fece8d9eb44b24814b20e75
Host:     Debian 12 Bookworm arm64 container
Qt:       5.15.8
Compiler: GCC 12.2.0
Patches:  0001-disable-angelscript-jit-on-non-x86.patch
          0002-add-arm64-angelscript-native-calling-conventions.patch

The AngelScript JIT bundled with SimulIDE generates x86/x86-64 machine code.
Using it on arm64 would crash when a scripted component executes, so this
build uses AngelScript's portable interpreter instead. AngelScript 2.35.1
also lacks the Linux/AArch64 native system-call implementation, so the
arm64 callfunc implementation from upstream AngelScript is included.
EOF

# Compute runtime library dependencies from the installed binary.
depdir=$(mktemp -d "$WORKDIR/depcheck.XXXXXX")
mkdir -p "$depdir/debian"
cat > "$depdir/debian/control" <<'EOF'
Source: simulide
Section: electronics
Priority: optional
Maintainer: Local Build <root@localhost>
Standards-Version: 4.6.2

Package: simulide
Architecture: any
Description: SimulIDE circuit simulator
EOF
if ! (cd "$depdir" && dpkg-shlibdeps -O "$stage$APPDIR/simulide" > shlibs.out 2> shlibs.err); then
    cat "$depdir/shlibs.err" >&2
    rm -rf "$depdir"
    exit 1
fi
shlibs=$(sed -n 's/^shlibs:Depends=//p' "$depdir/shlibs.out" | paste -sd, -)
rm -rf "$depdir"
if [ -z "$shlibs" ]; then
    echo "error: dpkg-shlibdeps did not return dependencies" >&2
    exit 1
fi

cat > "$stage/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Architecture: $ARCH
Maintainer: Local Build <root@localhost>
Installed-Size: INSTALLED_SIZE
Depends: $shlibs
Recommends: libqt5multimedia5-plugins, xdg-utils
Section: electronics
Priority: optional
Homepage: https://github.com/Arcachofo/SimuliDE_110
Description: SimulIDE real-time electronic circuit simulator
 SimulIDE is a simple real-time electronic circuit simulator intended for
 hobbyists and students. It supports analog and digital circuits and
 microcontrollers including PIC, AVR and Arduino, and includes a code editor
 and basic debugger.
 .
 This package contains the SimulIDE desktop application and its component
 and example libraries.
EOF

installed_size=$(du -sk "$stage" | cut -f1)
sed -i "s/INSTALLED_SIZE/$installed_size/" "$stage/DEBIAN/control"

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
