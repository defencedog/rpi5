#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[ERR] Please run with sudo: sudo ./uninstall.sh" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="/boot/firmware/config.txt"

"${SCRIPT_DIR}/scripts/ina219-bind.sh" --unbind 0x40 1 2>/dev/null || true
rm -f /etc/modules-load.d/i2c-dev.conf

if [[ -f "${CFG}.bak.pre_i2c" ]]; then
    cp -a "${CFG}.bak.pre_i2c" "$CFG"
    sync
    echo "[OK] Restored ${CFG} from ${CFG}.bak.pre_i2c (reboot to apply)."
else
    echo "[WARN] Backup ${CFG}.bak.pre_i2c not found; ${CFG} left untouched."
fi
