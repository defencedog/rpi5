#!/usr/bin/env bash
set -euo pipefail

echo "================================================================"
echo "  Raspberry Pi 5 (BCM2712) — Generic I2C1 (i2c-1) Installer"
echo "================================================================"

if [[ $EUID -ne 0 ]]; then
    echo "[ERR] Please run this installer with sudo: sudo ./install.sh" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="/boot/firmware/config.txt"

echo "[1/3] Backing up ${CFG} and enabling generic I2C1 (dtparam=i2c_arm=on)..."
if [[ -f "$CFG" && ! -f "${CFG}.bak.pre_i2c" ]]; then
    cp -a "$CFG" "${CFG}.bak.pre_i2c"
    echo "      Backed up previous config to ${CFG}.bak.pre_i2c"
fi
if grep -qE '^#?dtparam=i2c_arm=' "$CFG"; then
    sed -i -E 's|^#?dtparam=i2c_arm=.*|dtparam=i2c_arm=on|' "$CFG"
else
    printf "\n# Enable generic I2C1 on GPIO2 (Pin 3) / GPIO3 (Pin 5)\ndtparam=i2c_arm=on\n" >> "$CFG"
fi

echo "[2/3] Installing /etc/modules-load.d/i2c-dev.conf..."
install -m 0644 "${SCRIPT_DIR}/config/i2c-dev.conf" /etc/modules-load.d/i2c-dev.conf

echo "[3/3] Ensuring i2c-tools is installed..."
if ! command -v i2cdetect >/dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq i2c-tools
fi
sync

echo
echo "================================================================"
echo "[SUCCESS] Generic I2C1 enabled in ${CFG}."
echo "Power off / reboot to activate /dev/i2c-1, then run:"
echo "  i2cdetect -y 1"
echo "  sudo ./scripts/ina219-bind.sh"
echo "  ./scripts/ina219-read.sh"
echo "================================================================"
