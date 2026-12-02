# droidcam-cli 2.2.0 for Raspberry Pi 5 (Debian 12 / arm64)

| | |
| :--- | :--- |
| **Package** | `droidcam-cli_2.2.0-1_arm64.deb` |
| **Target** | Debian 12 Bookworm / Raspberry Pi 5 / aarch64 |
| **Upstream** | [dev47apps/droidcam-linux-client](https://github.com/dev47apps/droidcam-linux-client) |
| **Upstream tag** | `v2.2.0` |
| **License** | GPL-2.0 |

DroidCam turns an Android or iOS phone into a webcam. This package contains
only the **command-line client**, `droidcam-cli`, built from upstream
`v2.2.0` for Raspberry Pi 5.

The CLI receives the phone's camera stream over Wi-Fi or USB and writes it to
a **v4l2loopback** video device, which desktop applications such as OBS,
Zoom, or VLC can then use as a normal webcam.

This package does **not** include the GTK GUI client and does **not** include
a kernel module. It is a manual CLI tool; nothing starts at boot.

---

## 1. Tested Environment

| Item | Value |
| :--- | :--- |
| Hardware | Raspberry Pi 5 |
| OS | Debian GNU/Linux 12 (bookworm), Raspberry Pi OS 64-bit |
| Kernel | `6.12.115+rpt-rpi-v8` |
| Architecture | `aarch64` / `arm64` |
| glibc | `2.36` |
| Package | `droidcam-cli 2.2.0-1` |
| v4l2loopback | `0.13.2` (DKMS), `/dev/video5` card `DroidCam` |
| snd-aloop | in-kernel, card `Loopback` (index 2), Pro Audio profile |
| Test date | 2026-12-02 |

The package was installed with `apt`, and `droidcam-cli` was verified to start
and print its usage. No shared libraries were missing.

The standard `v4l2loopback` module was installed, loaded, and configured to
load at boot, creating `/dev/video5` with card label `DroidCam` (see section 4).

---

## 2. Directory Contents

| File | Purpose |
| :--- | :--- |
| `droidcam-cli_2.2.0-1_arm64.deb` | Prebuilt aarch64 package |
| `droidcam-cli_2.2.0-1_arm64.deb.sha256` | Package checksum |
| `README.md` | This guide |

Verify the package before installing:

```bash
cd files_tools/droidcam-cli
sha256sum -c droidcam-cli_2.2.0-1_arm64.deb.sha256
```

Expected SHA-256:

```text
bb850ab224c7597dfa55c72a7e5219bb0b9e9c541ba966f6cf5e3d2da9b54b74
```

---

## 3. Install

Simulate the install first and check for removals or conflicts:

```bash
sudo apt-get install -s ./droidcam-cli_2.2.0-1_arm64.deb
```

If the simulation is clean, install it:

```bash
sudo apt update
sudo apt install ./droidcam-cli_2.2.0-1_arm64.deb
```

`apt` resolves the runtime dependencies:

- `libc6 (>= 2.34)`
- `libasound2 (>= 1.2.8)`
- `libspeex1 (>= 1.2~)`
- `libswscale6 (>= 7:5.1.9)`
- `libturbojpeg0 (>= 1:2.1.5)`
- `libusbmuxd6 (>= 2.0.2)`

Verify the installation:

```bash
command -v droidcam-cli
dpkg-query -W -f='${Package} ${Version} ${Architecture}\n' droidcam-cli
ldd "$(command -v droidcam-cli)" | grep 'not found' || echo "no missing libraries"
droidcam-cli
```

Running `droidcam-cli` with no arguments prints the usage text and exits.

To remove it:

```bash
sudo apt remove droidcam-cli
```

---

## 4. Set Up a Video Device (v4l2loopback)

`droidcam-cli` needs a v4l2loopback output device before a viewer can see the
camera. Upstream also ships its own `v4l2loopback-dc` module, but the project
explicitly supports the **standard v4l2loopback** module. This package uses the
standard module and does not build or install `v4l2loopback-dc`.

### 4.1 Install the module

DKMS builds the module for the running kernel:

```bash
sudo apt update
sudo apt install v4l2loopback-dkms v4l2loopback-utils v4l-utils
```

`v4l2loopback-utils` provides `v4l2loopback-ctl`; `v4l-utils` provides
`v4l2-ctl`, used below to verify the device.

DKMS needs the matching kernel headers. They are usually already present on
Raspberry Pi OS; if the build fails, install the header package for the running
kernel and complete any pending DKMS configuration:

```bash
sudo apt install "linux-headers-$(uname -r)"
sudo dpkg --configure -a
```

On Raspberry Pi OS the header meta-packages are `linux-headers-rpi-2712`
(Pi 5) and `linux-headers-rpi-v8` (Pi 4/400).

Check that the module was built for the running kernel:

```bash
dkms status | grep v4l2loopback
modinfo v4l2loopback | grep -E '^(version|filename)'
```

### 4.2 Load the module

`droidcam-cli` does not load the module itself; it only opens an existing
`/dev/videoN`. Load it once now:

```bash
sudo modprobe v4l2loopback exclusive_caps=1 video_nr=5 card_label="DroidCam"
```

Confirm the device exists and is the loopback device:

```bash
ls -l /dev/video5
cat /sys/class/video4linux/video5/name   # DroidCam
v4l2-ctl -d /dev/video5 --info           # Driver name: v4l2 loopback
```

> On a Raspberry Pi 5, `v4l2-ctl --list-devices` can abort with
> `Cannot open device /dev/video0, exiting.` because of the ISP/HEVC nodes.
> Query the device directly with `-d /dev/video5` instead.

The device is created as `root:video` with mode `0660`. Add your user to the
`video` group if needed, then log out and back in:

```bash
id -nG | grep -qw video || sudo usermod -aG video "$USER"
```

### 4.3 Tested state on this Pi

On the Raspberry Pi 5 tested on 2026-12-02:

| Item | Value |
| :--- | :--- |
| Module | `v4l2loopback 0.13.2` (DKMS), built for `6.12.115+rpt-rpi-v8` |
| Device | `/dev/video5` |
| Card label | `DroidCam` |
| Capabilities | Video Output + Video Capture (`exclusive_caps=1`) |
| Permissions | `root:video`, mode `0660` |
| Boot loading | enabled (see 4.4) |

### 4.4 Load at boot (enabled on this Pi)

`droidcam-cli` does **not** auto-load `v4l2loopback`; it only uses an existing
`/dev/videoN`. On the tested Pi the module is therefore configured to load
automatically at boot, with the same options, using these two files:

| File | Contents |
| :--- | :--- |
| `/etc/modprobe.d/v4l2loopback.conf` | `options v4l2loopback exclusive_caps=1 video_nr=5 card_label="DroidCam"` |
| `/etc/modules-load.d/v4l2loopback.conf` | `v4l2loopback` |

`systemd-modules-load` reads them during boot. Apply them without rebooting:

```bash
echo 'options v4l2loopback exclusive_caps=1 video_nr=5 card_label="DroidCam"' \
  | sudo tee /etc/modprobe.d/v4l2loopback.conf
echo v4l2loopback | sudo tee /etc/modules-load.d/v4l2loopback.conf
sudo systemctl restart systemd-modules-load
```

To go back to manual loading instead:

```bash
sudo rm -f /etc/modprobe.d/v4l2loopback.conf /etc/modules-load.d/v4l2loopback.conf
sudo modprobe -r v4l2loopback
```

> Building droidcam's own `v4l2loopback-dc` module (upstream `install-video`)
> must be done natively on the Pi against the running kernel headers. It is
> not part of this package. The standard module above is sufficient for the
> CLI.

---

## 5. Audio / Microphone (snd-aloop)

DroidCam sends the phone's microphone audio over the same connection. With
`-a`, `droidcam-cli` writes that audio to the standard Linux **ALSA loopback**
(`snd-aloop`) card, and a meeting app records that card as its microphone.

> Without `snd-aloop` loaded, `droidcam-cli -a` prints
> `Audio loopback device not found. Is snd_aloop loaded?`

The module belongs to the Raspberry Pi kernel; no package is required.

### 5.1 End-to-end procedure (quick reference)

```bash
sudo modprobe snd-aloop      # only needed once; auto-loads at boot (see 5.2)
droidcam-cli -a <ip> <port>
```

Then, with the phone connected and audio flowing:

1. Open **pavucontrol** → **Configuration** tab.
2. There are usually several devices called **"Built-in Audio"**; one of them is
   the DroidCam/loopback card — try the **bottom** one.
3. Choose the profile **Pro Audio** (on the other profiles the input does not
   seem to work).
4. Go to the **Input Devices** tab.
5. Check which **VU meter** reacts to the phone's audio input — that is the
   desired input device (it is often named **"Built-in Audio Pro 1"**).
6. Set it as the default input, or choose it inside Zoom / Google Meet.

The rest of this section explains each step and the boot-time configuration.

### 5.2 Load snd-aloop

If the module is not loaded yet, load it once by hand:

```bash
sudo modprobe snd-aloop
# optionally pin the card index (the installed boot config uses index=2):
# sudo modprobe snd-aloop index=2
cat /proc/asound/cards     # a "Loopback" card should appear
```

**On the tested Pi this is already done automatically at boot, so you do not
need to run the command above on every boot.** `systemd-modules-load` loads
`snd-aloop` early in boot from these files:

| File | Contents |
| :--- | :--- |
| `/etc/modules-load.d/droidcam-snd-aloop.conf` | `snd-aloop` |
| `/etc/modprobe.d/droidcam-snd-aloop.conf` | `options snd-aloop index=2` |

You can confirm the service processes those files without rebooting:

```bash
sudo SYSTEMD_LOG_LEVEL=debug /lib/systemd/systemd-modules-load 2>&1 | grep snd-aloop
# apply: /etc/modules-load.d/droidcam-snd-aloop.conf
# Loading module: snd-aloop
```

`droidcam-cli` never loads the module itself, so this boot-time entry is what
makes `-a` work unattended. To stop loading it at boot, remove the two files
above (or just `/etc/modules-load.d/droidcam-snd-aloop.conf`).

### 5.3 Expose the loopback as a PipeWire/PulseAudio input

Raspberry Pi OS Bookworm uses **PipeWire** (with `pipewire-pulse`). The loopback
card appears as a "Built-in Audio" device. There are several "Built-in Audio"
entries; the DroidCam/loopback one is usually the **bottom** one. Set it to the
**Pro Audio** profile — on the other profiles the input does not seem to work:

1. Open **pavucontrol** → **Configuration** tab.
2. Find the entry whose card is **Loopback** (the bottom "Built-in Audio"
   entry).
3. Set its profile to **Pro Audio**.

Or from the command line:

```bash
pactl set-card-profile alsa_card.platform-snd_aloop.0 pro-audio
pactl list short sources | grep pro-input
```

This exposes two inputs, `...pro-input-0` and `...pro-input-1`. `droidcam-cli`
writes to loopback **playback device 0**, which the ALSA loopback routes to
**capture device 1**, so the input that carries the phone audio is normally
`...pro-input-1`.

### 5.4 Pick the microphone

1. Start a session with audio: `droidcam-cli -a ...` (see section 6).
2. Open **pavucontrol** → **Input Devices** tab.
3. Watch the VU meters. The one that moves with the phone is the DroidCam mic —
   it is often named **"Built-in Audio Pro 1"** (normally fed by loopback
   capture device 1).
4. Set it as the default input (green check), or pick it inside Zoom / Google
   Meet / the browser's microphone list.

> The name shown to apps is generic ("Built-in Audio Analog Stereo" or
> "Built-in Audio Pro"). Identify the right one by the reacting VU meter, not
> by the name.

### 5.5 Notes

- Output — hearing the other people — still needs a real sink (HDMI, USB, or
  Bluetooth). Do not leave the loopback as the default output, or you will hear
  nothing. Keep the real output device as the default sink.
- `droidcam-cli` does not create the loopback card; it must already exist.

---

## 6. Usage

### 6.1 Wi-Fi Connection

The DroidCam phone app displays the connection data on screen. Use the IP
address and port exactly as shown, as the two positional arguments:

```bash
droidcam-cli <ip> <port>
```

For example, if the app shows IP `192.168.1.50` and port `4747`:

```bash
droidcam-cli 192.168.1.50 4747
```

To use the loopback device created above explicitly, add `-dev`:

```bash
droidcam-cli -dev=/dev/video5 192.168.1.50 4747
```

> If you run the binary from a source checkout instead of the installed
> package, the command is `./droidcam-cli ...`. The installed package puts it
> on `PATH` as `droidcam-cli`.

Open the viewer (OBS, VLC, etc.) and select the `DroidCam` video device.

### 6.2 USB / ADB Connection (Android)

With USB debugging enabled and `adb` available:

```bash
droidcam-cli adb 4747
```

For a specific device:

```bash
ANDROID_SERIAL=<serial> droidcam-cli adb 4747
```

List serials with `adb devices`.

### 6.3 iOS Connection

```bash
droidcam-cli ios 4747
```

### 6.4 Listen Mode

Video only, waits for a connection:

```bash
droidcam-cli -l 4747
```

### 6.5 Common Options

| Option | Meaning |
| :--- | :--- |
| `-v` | Enable video (default) |
| `-a` | Enable audio (needs an ALSA loopback setup) |
| `-vflip` / `-hflip` | Flip the image vertically / horizontally |
| `-nocontrols` | Do not read interactive commands from stdin |
| `-dev=PATH` | Use a specific v4l2loopback device, e.g. `-dev=/dev/video5` |
| `-size=WxH` | Video size, e.g. `640x480`, `1280x720`, `1920x1080` (standard v4l2loopback only) |

Press `?` while streaming (without `-nocontrols`) for the interactive command
list. Stop with Ctrl-C.

---

## 7. Troubleshooting

### `droidcam-cli` prints usage instead of connecting

That is the expected behavior when the arguments are missing. Pass either
`<ip> <port>`, `adb <port>`, `ios <port>`, or `-l <port>`.

### `No v4l2loopback device found` / no picture in the viewer

Load the standard module and confirm the device was created:

```bash
sudo modprobe v4l2loopback exclusive_caps=1 video_nr=5 card_label="DroidCam"
v4l2-ctl --list-devices
droidcam-cli -dev=/dev/video5 <ip> <port>
```

Some viewers only show the device after the CLI is already streaming, and
`exclusive_caps=1` makes the device advertise capture capability correctly.
If `video_nr=5` is taken, choose another number and use the matching `-dev=`.

### Cannot connect over Wi-Fi

Check that the phone and the Pi are on the same network and that the port from
the phone app is reachable:

```bash
ping -c 2 <phone-ip>
ss -lun | grep <port>
```

### `Audio loopback device not found. Is snd_aloop loaded?`

`snd-aloop` is not loaded. See section 5. In short:

```bash
sudo modprobe snd-aloop index=2
pactl set-card-profile alsa_card.platform-snd_aloop.0 pro-audio
```

### Error opening `/dev/videoN`

The node belongs to the `video` group. If your user is not in it:

```bash
sudo usermod -aG video "$USER"
```

Log out and back in afterwards.

---

## 8. Package Provenance

- Upstream source: <https://github.com/dev47apps/droidcam-linux-client>
- Tag: `v2.2.0`
- Commit: `f0bb3de08203a409f05792c1ef3fa04701da81dd`
- Build target: `make droidcam-cli`
- Build host: Debian 12 arm64 container named `droidcam-arm64` under QEMU on a
  Proxmox host, workspace `/root/builds/droidcam-linux-client`
- Build dependencies: `build-essential`, `pkg-config`, `libavutil-dev`,
  `libswscale-dev`, `libasound2-dev`, `libspeex-dev`, `libusbmuxd-dev`,
  `libplist-dev`, `libturbojpeg0-dev`
- Linked shared libraries: `libswscale.so.6`, `libturbojpeg.so.0`,
  `libusbmuxd-2.0.so.6`, `libspeex.so.1`, `libasound.so.2`, `libc.so.6`
- Max required glibc symbol: `GLIBC_2.34`
- License: GPL-2.0

The package contains no credentials, tokens, account names, or host-specific
state. The GTK GUI client and any kernel module are not included.
