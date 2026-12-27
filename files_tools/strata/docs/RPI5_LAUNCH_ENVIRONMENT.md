# Strata on Raspberry Pi 5 — Launch Environment

This document records the environment variables, session assumptions, and wrapper we use to launch Strata 1.5.1 properly on **Raspberry Pi 5** ( Debian 12 bookworm, aarch64, glibc 2.36, Xorg 21.1.7 / xorgxrdp 1:0.9.19-1 on `DISPLAY=:10`, XFCE 4.18).

The `.deb` package and `/usr/bin/strata` binary are unchanged. Everything below is runtime configuration for the user session.

## 1. Summary — required and recommended variables

| Variable | Value | Required? | Purpose |
| --- | --- | --- | --- |
| `VK_ICD_FILENAMES` | `/nonexistent/strata-no-vulkan.icd.json` | Required **only** on X11 displays without DRI3 (our xrdp/Xorg `DISPLAY=:10`) | Hides Vulkan ICDs so Rune skips Vulkan/llvmpipe and uses `CpuPainter` |
| `VK_DRIVER_FILES` | `/nonexistent/strata-no-vulkan.icd.json` | Same as above (Mesa Vulkan loader compatibility) | Newer spelling of `VK_ICD_FILENAMES`; set both to cover loader versions |
| `DISPLAY` | `:10` (session `:10.0`) | Provided by XFCE/xrdp | X11 target display |
| `XDG_SESSION_TYPE` | `x11` | Provided by XFCE session | Tells our wrapper to inspect DRI3 |
| `XDG_RUNTIME_DIR` | `/run/user/<uid>` | Provided by systemd-logind | Wayland/D-Bus runtime directory |
| `DBUS_SESSION_BUS_ADDRESS` | `unix:path=/run/user/<uid>/bus` | Provided by XFCE session | Single-instance D-Bus and desktop integrations |
| `LANG` | `en_US.UTF-8` | Recommended | Locale; `LC_ALL=en_US` is also present in the session |
| `RUNE_GPU_LOG=1` | `1` | Diagnostic only | Prints Rune GPU/adapter/presenter selection to stderr |
| `RUNE_PERF_WARN=1` | `1` | Diagnostic only | Prints CPU-first `needs_gpu` / performance diagnostics |
| `STRATA_FORCE_CPU=1` | `1` | Optional (our wrapper only) | Forces the CPU-renderer workaround even if `xdpyinfo` detects DRI3 |

Hardware DRI3 X11 sessions (e.g. physical HDMI/v3d with a compositor providing DRI3) and Wayland sessions do **not** need the Vulkan-hiding variables; keep Rune's default GPU/Vulkan path there.

## 2. Why the Vulkan override is needed on our rpi5 session

Our rpi5 desktop is reached over xrdp/Xorg (`xorgxrdp` 1:0.9.19-1, Xorg `21.1.7-3+rpt3+deb12u13`). `/etc/X11/xrdp/xorg.conf` contains:

```text
Option "DRMDevice" ""
Option "DRI3" "1"
```

However, `xdpyinfo -display :10` reports **no DRI3 extension**. Rune's default Linux Vulkan path then behaves as follows (observed with `RUNE_GPU_LOG=1`):

1. Rune picks `V3D 7.1.10` (wgpu; Vulkan, IntegratedGpu).
2. Vulkan presentation logs `vulkan: No DRI3 support detected - required for presentation`.
3. Rune falls back to `llvmpipe (LLVM 15.0.6, 128 bits)` (wgpu; Vulkan, Cpu).
4. `wgpu` Vulkan/llvmpipe presents to the xrdp X11 window, but the mapped 1200×760 window is solid black in both window and root captures (first frame presents in ~2–7 s, CPU 70–160%).
5. Hiding Vulkan ICDs makes Rune log `rune: no GPU: no GPU adapter: No suitable graphics adapter found...` and use `CpuPainter`; the window presents in ~0.1–0.2 s with ~900–1260 distinct Tokio Night theme colors and ~3–10% idle CPU.

Strata uses `WindowOptions::default().borderless(true).transparent(true)` (`crates/strata-app/src/host/mod.rs`). Because the window is transparent, Rune's `CpuFirst::opens_on_cpu()` returns `false` even with `RUNE_CPU_FIRST=only`, so the CPU-first env var alone does not avoid the software Vulkan adapter.

## 3. Variables tested and their behavior

| Setting | Result on `DISPLAY=:10` (xrdp / no DRI3) |
| --- | --- |
| Default (no overrides) | **Black window**; Vulkan V3D → DRI3 error → llvmpipe |
| `VK_ICD_FILENAMES=/nonexistent/strata-no-vulkan.icd.json` + `VK_DRIVER_FILES=/nonexistent/strata-no-vulkan.icd.json` | **Working**: Rune `no GPU` → `CpuPainter`, renders Tokio Night UI in ~0.1–0.2 s |
| `RUNE_CPU_FIRST=only` | Still selects Vulkan/llvmpipe because the window is transparent; **black window** |
| `RUNE_GPU_BACKEND=gl` | Ignored: Rune was built without the `gles` feature; still Vulkan/llvmpipe |
| `WGPU_BACKEND=gl` | Ignored for the same reason; still Vulkan/llvmpipe |
| `WGPU_ADAPTER_NAME=nonexistent` | Fails startup: `strata: could not create the window main: no GPU adapter matches WGPU_ADAPTER_NAME=...` and exits |

Note: our XFCE terminal environment also has `WGPU_BACKEND=vulkan` and `WGPU_POWER_PREF=high`. They are harmless and not required for the CPU workaround. `RUNE_GPU_LOG=1` / `RUNE_PERF_WARN=1` are diagnostic only.

## 4. Installed wrapper (`~/.local/bin/strata`)

We installed a user-level wrapper ahead of `/usr/bin/strata` in `PATH` (mode 0755). XFCE session `PATH` starts with `~/.local/bin`, and `/usr/share/applications/io.github.lgse.Strata.desktop` uses `Exec=strata %U`, so both terminal launches and desktop-menu launches go through the wrapper.

```sh
#!/bin/sh
# Launch /usr/bin/strata, forcing Rune's CPU compositor on remote X11
# displays without DRI3 (such as xrdp/Xorg), where wgpu Vulkan/llvmpipe
# presents a black window. Hardware DRI3 displays keep the default backend.
if [ "${XDG_SESSION_TYPE:-}" != "wayland" ] && [ -n "${DISPLAY:-}" ]; then
    force_cpu=0
    if [ "${STRATA_FORCE_CPU:-0}" = "1" ]; then
        force_cpu=1
    elif command -v xdpyinfo >/dev/null 2>&1; then
        if ! xdpyinfo -display "$DISPLAY" 2>/dev/null | grep -q 'DRI3'; then
            force_cpu=1
        fi
    fi
    if [ "$force_cpu" = "1" ]; then
        # Prevent wgpu/Vulkan ICD discovery; Rune then uses CpuPainter.
        export VK_ICD_FILENAMES=/nonexistent/strata-no-vulkan.icd.json
        export VK_DRIVER_FILES=/nonexistent/strata-no-vulkan.icd.json
    fi
fi
exec /usr/bin/strata "$@"
```

Behavior:

- Non-Wayland X11 (`DISPLAY` set) + no DRI3 (or `xdpyinfo` missing) → exports `VK_ICD_FILENAMES` and `VK_DRIVER_FILES`, then execs `/usr/bin/strata`.
- Wayland sessions → untouched.
- X11 with DRI3 → untouched (keeps hardware Vulkan path).
- `STRATA_FORCE_CPU=1` → forces the CPU path regardless of DRI3 detection.
- Passes all arguments (`"$@"`) through.

## 5. Exact launch commands

Preferred (through the wrapper):

```sh
strata
```

Or from the XFCE desktop menu / File Manager entry:

```sh
gio launch /usr/share/applications/io.github.lgse.Strata.desktop
```

Direct `/usr/bin/strata` without relying on `~/.local/bin`:

```sh
VK_ICD_FILENAMES=/nonexistent/strata-no-vulkan.icd.json \
VK_DRIVER_FILES=/nonexistent/strata-no-vulkan.icd.json \
/usr/bin/strata
```

Diagnostic launch to verify renderer selection:

```sh
RUNE_GPU_LOG=1 RUNE_PERF_WARN=1 strata 2>strata-debug.log
grep -E 'rune: (no GPU|the GPU is software|window presented)' strata-debug.log
```

Expected healthy output for the xrdp CPU workaround includes lines like:

```text
rune: no GPU: no GPU adapter: No suitable graphics adapter found; ...
rune: the GPU is software or deferred: the window stays on the CPU renderer until a frame needs the GPU
application window presented elapsed_ms=...
```

Verify DRI3 presence and wrapper variables:

```sh
xdpyinfo -display "$DISPLAY" | grep DRI3 || echo "DRI3 absent (xrdp): CPU workaround needed"
pgrep -a -x strata
tr '\0' '\n' < "/proc/$(pgrep -x strata)/environ" | grep -E '^(VK_|WGPU_|RUNE_|DISPLAY=|XDG_SESSION_TYPE=)'
```

## 6. Harmless warnings

- `xkbcommon` emits `errors encountered parsing Compose file .../iso8859-1/Compose` because of the host locale setup (`LC_ALL=en_US`, `LC_TIME=en_DK.UTF-8`). This does not prevent rendering.
- Occasional `bwrap`/Landlock or portal messages on startup are non-fatal; the package runs and renders.

## 7. Residual notes / upstream ideas

- No `.deb` rebuild was needed for this fix. `/usr/bin/strata` and `strata_1.5.1-1~bookworm1_arm64.deb` are unchanged from the build.
- Installing `mesa-vulkan-drivers`/`lvp_icd` does not help over xrdp because xorgxrdp lacks the DRI3 extension required by Vulkan WSI presentation.
- Upstream could make this automatic by detecting a missing DRI3 extension on X11 (or letting transparent windows fall back to `CpuPainter` when only a software Vulkan adapter is available), rather than requiring users to hide Vulkan ICDs.
- See [../patches/rpi5-xrdp-cpu-fallback.md](../patches/rpi5-xrdp-cpu-fallback.md) for the shareable write-up and [../patches/files/strata-rpi5-xrdp-wrapper.sh](../patches/files/strata-rpi5-xrdp-wrapper.sh) for the script copy.
