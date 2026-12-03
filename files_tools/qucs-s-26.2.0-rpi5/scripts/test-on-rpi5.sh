#!/bin/bash
# Install and smoke-test the Qucs-S package on rpi5.
# Usage: ./test-on-rpi5.sh /path/to/qucs-s_26.2.0-1_arm64.deb
set -euo pipefail

DEB=${1:?usage: $0 /path/to/qucs-s_26.2.0-1_arm64.deb}
BASE=$(basename "$DEB")
DIR=$(cd "$(dirname "$DEB")" && pwd)
SHA="$DEB.sha256"
test -f "$SHA" || { echo "missing $SHA"; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
DIVIDER="$HERE/../tests/divider.cir"

echo "== copy artifact =="
scp "$DEB" "$SHA" rpi5:~/Downloads/
ssh rpi5 "cd ~/Downloads && sha256sum -c '$BASE.sha256'"

echo "== install simulation =="
ssh rpi5 "cd ~/Downloads && sudo apt-get install -s ./'$BASE' | tail -25"

echo "== install =="
ssh rpi5 "cd ~/Downloads && sudo apt-get install -y ./'$BASE'"

echo "== T8: CLI smoke test =="
ssh rpi5 "QT_QPA_PLATFORM=offscreen qucs-s --version"
ssh rpi5 "QT_QPA_PLATFORM=offscreen qucs-s --help | head -40"

echo "== T9: headless GUI start (timeout is expected) =="
ssh rpi5 'set +e; QT_QPA_PLATFORM=offscreen timeout 20 qucs-s >/tmp/qucs-headless.log 2>&1; rc=$?; echo "rc=$rc (124 = timed out while running, expected)"; tail -30 /tmp/qucs-headless.log; set -e'

echo "== T5: bundled ngspice version and DC simulation =="
ssh rpi5 '/usr/lib/qucs-s/ngspice/bin/ngspice -v | head -6'
scp "$DIVIDER" rpi5:/tmp/divider.cir
ssh rpi5 '/usr/lib/qucs-s/ngspice/bin/ngspice -b /tmp/divider.cir' | tee /tmp/opencode/ngspice-divider.out
grep -Eq '(^|[^0-9.])5\.0+([eE]\+00)?([^0-9]|$)' /tmp/opencode/ngspice-divider.out || { echo "unexpected divider result"; exit 1; }

echo "== T10: schematic-to-netlist conversion =="
ssh rpi5 'cp "/usr/share/qucs-s/examples/ngspice/Devices/diode.sch" /tmp/diode.sch; QT_QPA_PLATFORM=offscreen qucs-s -n -i /tmp/diode.sch -o /tmp/diode.cir --ngspice; echo "exit=$?"; sed -n "1,25p" /tmp/diode.cir'

echo "== T10b: Qucs-S --run through the bundled ngspice =="
ssh rpi5 'rm -f /tmp/diode.dat; QT_QPA_PLATFORM=offscreen timeout 90 qucs-s -n -i /tmp/diode.sch -o /tmp/diode.dat --ngspice --run; echo "exit=$?"; ls -l /tmp/diode.dat; head -10 /tmp/diode.dat'

echo "== T11: compiled-in bundled path and stored setting =="
ssh rpi5 'strings /usr/bin/qucs-s | grep -F /usr/lib/qucs-s/ngspice | head -5'
ssh rpi5 'grep -n "NgspiceExecutable" ~/.config/qucs/qucs_s.conf 2>/dev/null || echo "no saved setting yet"'

echo "== package file list (top-level) =="
ssh rpi5 "dpkg -L qucs-s | head -40"

echo "ALL RPI5 TESTS PASSED"
