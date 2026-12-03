#!/bin/bash
# Build the qucs-s .deb inside the Debian 12 arm64 container.
# Expects:
#   /work/stage/qucs-s/usr/...        Qucs-S DESTDIR install tree
#   /usr/lib/qucs-s/ngspice/...       private ngspice 47 prefix (installed in the container)
set -euo pipefail

VER=26.2.0
PKGNAME=qucs-s
ARCH=arm64
STAGE=/work/stage/qucs-s
NGS=/usr/lib/qucs-s/ngspice
PKGROOT=/work/pkg/${PKGNAME}_${VER}-1_${ARCH}

test -x "$STAGE/usr/bin/qucs-s" || { echo "missing $STAGE/usr/bin/qucs-s"; exit 1; }
test -x "$NGS/bin/ngspice" || { echo "missing $NGS/bin/ngspice"; exit 1; }

rm -rf "$PKGROOT"
mkdir -p "$PKGROOT/DEBIAN" "$PKGROOT/usr/lib/qucs-s" "$PKGROOT/usr/share/doc/qucs-s"

# Qucs-S install tree
cp -a "$STAGE/usr/." "$PKGROOT/usr/"

# Bundled ngspice 47 in a private prefix (no conflict with Debian's ngspice)
cp -a "$NGS" "$PKGROOT/usr/lib/qucs-s/"

# Documentation and licenses
cp /work/src/README.md "$PKGROOT/usr/share/doc/qucs-s/README.md"
cp /work/src/COPYING "$PKGROOT/usr/share/doc/qucs-s/copyright"
cp /work/src-ngspice/COPYING "$PKGROOT/usr/share/doc/qucs-s/ngspice-COPYING"
cp /work/patches/0001-bundled-ngspice-path.patch "$PKGROOT/usr/share/doc/qucs-s/"
if [ -f /work/QUCS-S-BUILD.md ]; then
    cp /work/QUCS-S-BUILD.md "$PKGROOT/usr/share/doc/qucs-s/QUCS-S-BUILD.md"
fi

# Compute shared-library dependencies with dpkg-shlibdeps
SHLIB_DIR=/work/pkg/shlibdeps
rm -rf "$SHLIB_DIR"
mkdir -p "$SHLIB_DIR/debian"
cat > "$SHLIB_DIR/debian/control" <<'EOF'
Source: qucs-s
Section: electronics
Priority: optional
Maintainer: ukhan <ukhan@localhost>
Build-Depends: debhelper-compat (= 13)
Standards-Version: 4.6.2

Package: qucs-s
Architecture: any
Depends: ${shlibs:Depends}, ${misc:Depends}
EOF

mapfile -t ELF < <(find "$PKGROOT" -type f -print0 | xargs -0 file | awk -F: '/ELF/{print $1}')
echo "ELF binaries found: ${#ELF[@]}"
( cd "$SHLIB_DIR" && dpkg-shlibdeps -O "${ELF[@]}" ) > /work/logs/shlibdeps.out 2> /work/logs/shlibdeps.err
SHLIBS=$(sed -n 's/^shlibs:Depends=//p' /work/logs/shlibdeps.out)
if [ -z "$SHLIBS" ]; then
    echo "dpkg-shlibdeps produced no shlibs:Depends"; cat /work/logs/shlibdeps.err; exit 1
fi

# Ensure the Qt platform plugins are a hard dependency
case ",$SHLIBS," in
    *",qt6-qpa-plugins,"*|*"qt6-qpa-plugins"*) : ;;
    *) SHLIBS="$SHLIBS, qt6-qpa-plugins" ;;
esac

INSTALLED_SIZE=$(du -sk "$PKGROOT" | cut -f1)

cat > "$PKGROOT/DEBIAN/control" <<EOF
Package: $PKGNAME
Version: $VER-1
Architecture: $ARCH
Maintainer: ukhan <ukhan@localhost>
Installed-Size: $INSTALLED_SIZE
Depends: $SHLIBS
Recommends: qt6-wayland
Section: electronics
Priority: optional
Homepage: https://ra3xdh.github.io
Description: Qucs-S circuit simulator with bundled ngspice 47
 Qucs-S is a Qt6 schematic capture and simulation front-end for SPICE
 engines. This package bundles ngspice 47 in a private prefix
 (/usr/lib/qucs-s/ngspice) and configures Qucs-S to use it by default.
 .
 It includes the Qucs-S GUI, the helper tools (filter, attenuator,
 transcalc, power combining, active filter, SPAR viewer, RxCalc and
 QucsatorRF), the component library and examples, desktop integration
 and translations.
EOF

chmod 0644 "$PKGROOT/DEBIAN/control" "$PKGROOT/DEBIAN/md5sums" 2>/dev/null || true
( cd "$PKGROOT" && find usr -type f -exec md5sum {} + > DEBIAN/md5sums )
chmod 0644 "$PKGROOT/DEBIAN/md5sums"

mkdir -p /work/dist
OUT=/work/dist/${PKGNAME}_${VER}-1_${ARCH}.deb
rm -f "$OUT" "$OUT.sha256"
dpkg-deb --root-owner-group -b "$PKGROOT" "$OUT"
( cd /work/dist && sha256sum "${PKGNAME}_${VER}-1_${ARCH}.deb" > "${PKGNAME}_${VER}-1_${ARCH}.deb.sha256" )

echo "=== control ==="
dpkg-deb -I "$OUT"
echo "=== size ==="
du -h "$OUT"
echo "=== sha256 ==="
cat "$OUT.sha256"
