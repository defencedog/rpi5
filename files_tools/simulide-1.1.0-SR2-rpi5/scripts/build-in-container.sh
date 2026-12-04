#!/bin/bash
#
# Reproduce the SimulIDE arm64 build and Debian package inside the
# Debian 12 build container.  Run as root from /work.
#
# Usage:
#   WORKDIR=/work ./scripts/build-in-container.sh
#
# The source archive and this repository's scripts must be under $WORKDIR.
set -euo pipefail

WORKDIR=${WORKDIR:-/work}
JOBS=${JOBS:-2}
SOURCE_TARBALL=${SOURCE_TARBALL:-$WORKDIR/downloads/simulide-1.1.0-SR2-source.tar.gz}
PATCH_DIR=${PATCH_DIR:-$WORKDIR/downloads}
PATCHES=(
    "$PATCH_DIR/0001-disable-angelscript-jit-on-non-x86.patch"
    "$PATCH_DIR/0002-add-arm64-angelscript-native-calling-conventions.patch"
)
PACKAGE_SCRIPT=${PACKAGE_SCRIPT:-$WORKDIR/package-deb.sh}

if [ ! -f "$SOURCE_TARBALL" ]; then
    echo "error: source archive not found: $SOURCE_TARBALL" >&2
    exit 1
fi
for patch_file in "${PATCHES[@]}"; do
    if [ ! -f "$patch_file" ]; then
        echo "error: patch not found: $patch_file" >&2
        exit 1
    fi
done
if [ ! -x "$PACKAGE_SCRIPT" ]; then
    echo "error: packaging script not executable: $PACKAGE_SCRIPT" >&2
    exit 1
fi

cd "$WORKDIR"
rm -rf src
tar xzf "$SOURCE_TARBALL" -C "$WORKDIR"
cd src
for patch_file in "${PATCHES[@]}"; do
    patch -p1 < "$patch_file"
done

cd build_XX
qmake
make -j"$JOBS"

cd "$WORKDIR"
WORKDIR="$WORKDIR" "$PACKAGE_SCRIPT"
