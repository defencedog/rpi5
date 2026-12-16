# Raspberry Pi 5 Generic I2C1 (`i2c-1`) & INA219 Power Monitoring Suite

**Target Board:** Raspberry Pi 5 Model B Rev 1.1 (`BCM2712` / RP1)  
**OS Environment:** Debian GNU/Linux 12 (`bookworm`, Raspberry Pi OS ARM64)  
**Kernel:** `Linux ukhanrpi5 6.12.115+rpt-rpi-v8 #1 SMP PREEMPT Debian 1:6.12.115-1+rpt1 aarch64`  
**Hardware Block:** RP1 `I2C1` Controller (exposed as `/dev/i2c-1` via `dtparam=i2c_arm=on`)  
**Active Header Pins:** Physical **Pin 1 (`3.3V`)**, **Pin 3 (`GPIO2` / `SDA1`)**, **Pin 5 (`GPIO3` / `SCL1`)**, **Pin 6 (`GND`)**  
**Drivers Used:** Built-in `i2c-designware` (RP1), `i2c-dev`, and native `ina2xx.ko.xz` (`CONFIG_SENSORS_INA2XX=m`) — **zero custom DTB patching or kernel compilation required**

---

## 1. Overview & Generic I2C Configuration Design

Unlike SBCs that require manually decompiling and patching a base `.dtb`, Raspberry Pi 5 enables the 40-pin `I2C1` bus cleanly through `/boot/firmware/config.txt`:

- `dtparam=i2c_arm=on` enables generic `I2C1` on **Pin 3 (`GPIO2` / `SDA1`)** and **Pin 5 (`GPIO3` / `SCL1`)** (which already include onboard `1.8 kΩ` pull-up resistors to `3.3V`).
- `/etc/modules-load.d/i2c-dev.conf` (`i2c-dev`) exposes `/dev/i2c-1` at boot.

### Why No Sensor Overlay Is Hardcoded in `config.txt`
- **No `ina219@40` overlay is hardcoded in `/boot/firmware/config.txt`.**
- Keeping `I2C1` generic leaves the bus and address `0x40` open for **any** I2C sensor (or multiple sensors in parallel) without editing `/boot/firmware/config.txt` or rebooting.
- Binding and shunt calibration for the INA219 are performed cleanly from userspace via `/sys/bus/i2c/devices/i2c-1/new_device` (`scripts/ina219-bind.sh`), and can be unbound anytime with `--unbind`.

---

## 2. Directory Structure

```text
i2c_enable/
├── README.md                                 # This documentation
├── ina219_hw688_rpi5_schematic.jpg           # 19.5V -> INA219 -> HW-688 -> Raspberry Pi 5 wiring diagram
├── install.sh                                # Enables dtparam=i2c_arm=on, i2c-dev, and i2c-tools
├── uninstall.sh                              # Unbinds INA219 and restores config.txt backup
├── config/
│   ├── i2c-dev.conf                          # /etc/modules-load.d/i2c-dev.conf
│   └── config.txt.patch                      # Exact diff applied to /boot/firmware/config.txt
└── scripts/
    ├── ina219-bind.sh                        # Manual bind/unbind & R100 shunt calibration helper
    ├── ina219-read.sh                        # Standalone unprivileged V/A/W readout script
    └── ina219-read.md                        # Companion guide: measured vs. calculated values
```

---

## 3. Hardware Wiring Schematic (19.5 V Laptop Charger → INA219 → HW-688 → Raspberry Pi 5)

The **INA219** (Robiz breakout, `R100` = `0.1 Ω` shunt, `0–26 V` bus range) is wired **high-side upstream** of an **HW-688** non-isolated DC-DC buck converter stepping a **19.5 V laptop charger** down to **5 V USB** feeding the Raspberry Pi 5's **USB-C power port**:

![INA219 Upstream of HW-688 Powering Raspberry Pi 5](./ina219_hw688_rpi5_schematic.jpg)

### Pinout Summary

| Signal | INA219 Pin | Destination | Notes |
| --- | --- | --- | --- |
| High-Side Supply In | `VIN+` | `+19.5V` (Laptop Charger `+`) | Safely within INA219 `26V` max bus voltage |
| High-Side Load Out | `VIN-` | `HW-688 IN+` | Measures upstream total system power |
| Logic Power | `VCC` | **Pin 1 (`3.3V`)** | **Use 3.3V (not 5V)** to keep `SDA`/`SCL` pull-ups at 3.3V logic |
| I2C Data | `SDA` | **Pin 3 (`GPIO2` / `SDA1`)** | Has onboard `1.8 kΩ` pull-up to `3.3V` |
| I2C Clock | `SCL` | **Pin 5 (`GPIO3` / `SCL1`)** | Has onboard `1.8 kΩ` pull-up to `3.3V` |
| Common Ground | `GND` | **Pin 6 (`GND`)** | Shares common `GND` with HW-688 `IN-` / `OUT-` *(Pin 9 `GND` also works)* |

---

## 4. Installation & CLI Commands

### Step 1 — Enable Generic I2C1 & Power-Cycle
```bash
cd i2c_enable
sudo ./install.sh
sudo poweroff
```
Connect the 4 INA219 jumper wires (`Pin 1, 3, 5, 6`) while unpowered, then power the Raspberry Pi 5 back on.

### Step 2 — Verify `/dev/i2c-1` & Raw I2C Scan (Before Binding `ina2xx`)
```bash
ls -la /dev/i2c-1
# crw-rw---- 1 root i2c 89, 1 Dec 16 08:29 /dev/i2c-1

pinctrl get 2,3
#  2: a3    pu | hi // GPIO2 = SDA1
#  3: a3    pu | hi // GPIO3 = SCL1

i2cdetect -y 1
```
Verified output (INA219 detected at default address **`0x40`**):
```text
     0  1  2  3  4  5  6  7  8  9  a  b  c  d  e  f
00:                         -- -- -- -- -- -- -- --
10: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
20: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
30: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
40: 40 -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
50: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
60: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
70: -- -- -- -- -- -- -- --
```

### Step 3 — Bind Native `ina2xx.ko.xz` & Calibrate Shunt Resistance (`R100` = `0.1 Ω`)

> **Important — Shunt Calibration:** When instantiated dynamically via `new_device`, the kernel `ina2xx` driver defaults to **`shunt_resistor = 10000` µΩ (`0.01 Ω`)** — which would report currents and power **10× too high** for the `R100` (`0.100 Ω`) shunt! You **must** write **`100000`** (µΩ) to `shunt_resistor` after binding.

```bash
# Using helper script (loads ina2xx, binds 0x40 on i2c-1, sets 100000 uOhm):
sudo ./scripts/ina219-bind.sh

# Equivalent manual CLI commands:
sudo modprobe ina2xx
echo ina219 0x40 | sudo tee /sys/bus/i2c/devices/i2c-1/new_device
echo 100000 | sudo tee /sys/bus/i2c/devices/1-0040/hwmon/hwmon*/shunt_resistor
```

#### Using a Different Shunt Resistor
Neither `/boot/firmware/config.txt` nor `scripts/ina219-read.sh` needs editing if you use a different shunt resistor—the kernel `ina2xx` driver recalculates `curr1_input` and `power1_input` live whenever `shunt_resistor` is updated (units are **micro-ohms**, $\Omega \times 1{,}000{,}000$):

```bash
# Pass address and shunt value (in uOhm) directly to ina219-bind.sh (works live):
sudo ./scripts/ina219-bind.sh 0x40 50000    # 0.05 Ohm (R050)
sudo ./scripts/ina219-bind.sh 0x40 10000    # 0.01 Ohm (R010)
sudo ./scripts/ina219-bind.sh 0x40 200000   # 0.20 Ohm (R200)

# Or write directly to sysfs at runtime:
echo 50000 | sudo tee /sys/bus/i2c/devices/1-0040/hwmon/hwmon*/shunt_resistor
```

To change the default permanently, edit `SHUNT_UOHM="${2:-100000}"` in `scripts/ina219-bind.sh`.

### Step 4 — Bound I2C Scan (After Binding `ina2xx.ko.xz` with `Rshunt = 100000 µΩ`) & Unbind
```bash
i2cdetect -y 1
```
Verified output (`UU` confirms the kernel `ina2xx` driver owns `0x40` on `/sys/bus/i2c/devices/1-0040/hwmon/hwmon5`):
```text
     0  1  2  3  4  5  6  7  8  9  a  b  c  d  e  f
00:                         -- -- -- -- -- -- -- --
10: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
20: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
30: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
40: UU -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
50: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
60: -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
70: -- -- -- -- -- -- -- --
```

To release `0x40` anytime without rebooting:
```bash
sudo ./scripts/ina219-bind.sh --unbind
# (or: echo 0x40 | sudo tee /sys/bus/i2c/devices/i2c-1/delete_device)
```

---

## 5. Reading Power Telemetry (`scripts/ina219-read.sh`)

See [scripts/ina219-read.md](./scripts/ina219-read.md) for a detailed breakdown of what the INA219 hardware ADC measures directly (`in0_input`, `in1_input`) vs. what is calculated (`curr1_input`, `power1_input`).

```bash
# Single snapshot (no sudo required)
./scripts/ina219-read.sh --once

# Continuous 1s monitor
./scripts/ina219-read.sh

# CSV logging
./scripts/ina219-read.sh --csv 1 > power_log.csv
```

### Verified Live Output on Raspberry Pi 5 (Idle)
```text
[2026-12-16 08:34:30] Bus: 19.836 V | Curr:  0.203 A ( 203 mA) | Power:  4.024 W | Shunt:  19 mV (R=0.100 Ohm)
[2026-12-16 08:34:31] Bus: 19.832 V | Curr:  0.145 A ( 145 mA) | Power:  2.868 W | Shunt:  17 mV (R=0.100 Ohm)
```
CSV mode (`--csv --once`):
```text
timestamp,bus_v,curr_a,power_w,shunt_mv
2026-12-16 08:34:31,19.784,0.159,3.156,14
```

---

## 6. Rollback / Uninstall

```bash
cd i2c_enable
sudo ./uninstall.sh
sudo reboot
```
