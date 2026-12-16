#!/usr/bin/env bash
set -euo pipefail

# Manual helper to bind or unbind the native Linux ina2xx hwmon driver on Raspberry Pi 5 I2C1 (i2c-1)
# Keeps /boot/firmware/config.txt generic (dtparam=i2c_arm=on) so I2C1 and 0x40 stay free for any sensor.
#
# Usage:
#   sudo ./ina219-bind.sh [i2c_addr_hex] [shunt_uohm] [i2c_bus]  (defaults: 0x40 100000 1)
#   sudo ./ina219-bind.sh --unbind [i2c_addr_hex] [i2c_bus]      (defaults: 0x40 1)

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    cat << 'HELP'
Usage:
  sudo ./ina219-bind.sh [i2c_addr] [shunt_uohm] [bus]   Bind ina219 and calibrate shunt (defaults: 0x40, 100000 uOhm, bus 1)
  sudo ./ina219-bind.sh --unbind [i2c_addr] [bus]       Unbind ina219 and free the I2C address (defaults: 0x40, bus 1)
HELP
    exit 0
fi

if [[ $EUID -ne 0 ]]; then
    echo "[ERR] Run with sudo: sudo $0 [--unbind] [0x40] [100000] [1]" >&2
    exit 1
fi

UNBIND=0
if [[ "${1:-}" == "--unbind" ]]; then
    UNBIND=1
    shift
fi

ADDR="${1:-0x40}"
if [[ "$UNBIND" -eq 1 ]]; then
    BUS="${2:-1}"
else
    SHUNT_UOHM="${2:-100000}"
    BUS="${3:-1}"
fi

if [[ ! -d "/sys/bus/i2c/devices/i2c-${BUS}" ]]; then
    echo "[ERR] /sys/bus/i2c/devices/i2c-${BUS} not found." >&2
    echo "      Ensure dtparam=i2c_arm=on is enabled in /boot/firmware/config.txt and rebooted." >&2
    exit 1
fi

ADDR_HEX="$(printf '%04x' "$((ADDR))")"
DEV_DIR="/sys/bus/i2c/devices/${BUS}-${ADDR_HEX}"

if [[ "$UNBIND" -eq 1 ]]; then
    if [[ -d "$DEV_DIR" ]]; then
        echo "$ADDR" > "/sys/bus/i2c/devices/i2c-${BUS}/delete_device"
        echo "[OK] Unbound ${BUS}-${ADDR_HEX} from i2c-${BUS} (address ${ADDR} is now free)."
    else
        echo "[INFO] Device ${BUS}-${ADDR_HEX} is not currently bound."
    fi
    exit 0
fi

modprobe ina2xx

if [[ ! -d "$DEV_DIR" ]]; then
    echo "ina219 ${ADDR}" > "/sys/bus/i2c/devices/i2c-${BUS}/new_device"
    sleep 0.2
else
    echo "[INFO] ${BUS}-${ADDR_HEX} is already bound."
fi

HWMON="$(ls -d "${DEV_DIR}/hwmon/hwmon"* 2>/dev/null | head -n 1 || true)"
if [[ -z "$HWMON" || ! -w "${HWMON}/shunt_resistor" ]]; then
    echo "[ERR] ina2xx hwmon directory not found under ${DEV_DIR}" >&2
    exit 1
fi

echo "$SHUNT_UOHM" > "${HWMON}/shunt_resistor"
echo "[OK] Bound ina219 at i2c-${BUS} (${ADDR}) -> ${HWMON}"
echo "     name=$(cat "${HWMON}/name"), shunt_resistor=$(cat "${HWMON}/shunt_resistor") uOhm"
