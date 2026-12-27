# rpi5 xrdp/Xorg Black Window — Root Cause and CPU-Fallback Workaround

**This is a runtime launch workaround, not a source patch.** No changes were made to the Strata `.deb`, `/usr/bin/strata`, or upstream source for this fix.

## Environment

- Host: Raspberry Pi 5, Debian 12 bookworm arm64, glibc `2.36-9+rpt2+deb12u14`
- Session: XFCE 4.18 under xrdp/Xorg, `DISPLAY=:10` (`:10.0`), Xorg `21.1.7-3+rpt3+deb12u13`, `xorgxrdp 1:0.9.19-1`
- Display server: `/etc/X11/xrdp/xorg.conf` has `Option "DRI3" "1"` but also `Option "DRMDevice" ""`; `xdpyinfo -display :10` confirms **DRI3 extension is absent**.

## Symptom

Strata launched and mapped its 1200×760 window on `DISPLAY=:10`, logged `application window presented elapsed_ms≈2000–7500`, and stayed alive using ~70–160% CPU. However, the window rendered **solid black** in both window capture (`import -window`) and root screenshot.

## Root cause (verified with `RUNE_GPU_LOG=1`)

1. Rune selects `"V3D 7.1.10" (wgpu; Vulkan, IntegratedGpu)`.
2. Vulkan X11 presentation logs: `vulkan: No DRI3 support detected - required for presentation` / `Note: you can probably enable DRI3 in your Xorg config`.
3. Rune falls back to `"llvmpipe (LLVM 15.0.6, 128 bits)" (wgpu; Vulkan, Cpu)`.
4. wgpu Vulkan/llvmpipe presents to the xrdp X11 window, but the resulting presentation is black.

Why common overrides alone did not work:

- Strata uses `WindowOptions::default().borderless(true).transparent(true).text_drag_and_drop(false)` (`crates/strata-app/src/host/mod.rs`). Rune's `CpuFirst::opens_on_cpu()` returns `false` whenever `transparent` is true (`crates/rune-host/src/window/cpu_first.rs`), including under `RUNE_CPU_FIRST=only`, so the transparent Strata window still opens on the GPU/software Vulkan path.
- Rune's Linux initial wgpu backend is `Backends::VULKAN` unless the `gles` feature is compiled (`crates/rune-gpu/src/backend.rs`). The release binary was built without `gles`; `RUNE_GPU_BACKEND=gl` and `WGPU_BACKEND=gl` did not switch it away from Vulkan/llvmpipe.
- `WGPU_ADAPTER_NAME=nonexistent` pins a non-existent adapter and fails startup: `strata: could not create the window main: no GPU adapter matches WGPU_ADAPTER_NAME=...` (no fallback when an adapter is pinned).

## Working fix

Make Vulkan driver discovery yield no adapter, without pinning `WGPU_ADAPTER_NAME`, so Rune's pre-swapchain GPU startup fails and its transparent-window fallback uses `CpuPainter`:

```sh
export VK_ICD_FILENAMES=/nonexistent/strata-no-vulkan.icd.json
export VK_DRIVER_FILES=/nonexistent/strata-no-vulkan.icd.json
strata
```

Rune recognizes both variables as explicit environment overrides (`crates/rune-host/src/render/vulkan_icd/discovery.rs::OVERRIDE_ENV_VARS`, which also includes `VK_ADD_DRIVER_FILES`, `VK_LOADER_DRIVERS_SELECT`, `VK_LOADER_DRIVERS_DISABLE`, etc.) and bypasses direct Vulkan ICD loading. wgpu then finds no Vulkan adapter; Rune logs:

```text
rune: no GPU: no GPU adapter: No suitable graphics adapter found; noop not requested, vulkan drivers/libraries could not be loaded, metal not requested, dx12 not requested, gl not requested, webgpu not requested
```

and falls back to `CpuPainter` (32-bit ARGB X11 visual / theme background). Observed results:

- First frame presents in ~0.1–0.2 s (vs ~2–7 s)
- Window renders the Tokio Night UI (e.g. `#16161e`, `#1f2335`, `#7aa2f7`; ~900–1260 unique colors)
- Idle CPU ~3–10% (vs 70–160%)
- No blank/black frame; verified with direct launch and desktop-entry launch via `gio launch /usr/share/applications/io.github.lgse.Strata.desktop`

## Tested environment matrix

| Setting on `DISPLAY=:10` | Observed result |
| --- | --- |
| Default (no overrides) | Black window; Vulkan V3D → DRI3 error → llvmpipe |
| `VK_ICD_FILENAMES=/nonexistent/strata-no-vulkan.icd.json` + `VK_DRIVER_FILES=/nonexistent/strata-no-vulkan.icd.json` | **Working**: `no GPU` → `CpuPainter`, non-black Tokio Night UI |
| `RUNE_CPU_FIRST=only` | Still Vulkan/llvmpipe on transparent window; black |
| `RUNE_GPU_BACKEND=gl` | Ignored (no `gles` feature); still Vulkan/llvmpipe; black |
| `WGPU_BACKEND=gl` | Ignored for same reason; still Vulkan/llvmpipe; black |
| `WGPU_ADAPTER_NAME=nonexistent` | Startup error: `no GPU adapter matches...`, exits |

Note: setting `VK_ICD_FILENAMES` and `VK_DRIVER_FILES` is harmless on machines with working hardware Vulkan too, but we intentionally scope it to non-Wayland X11 displays without DRI3 so hardware DRI3/Wayland users keep Rune's GPU path.

## Installed user-level wrapper

We installed `~/.local/bin/strata` (mode 0755), ahead of `/usr/bin/strata` in the XFCE session `PATH`. Because `/usr/share/applications/io.github.lgse.Strata.desktop` uses `Exec=strata %U`, both desktop menu launches and terminal `strata` invocations use the wrapper. A copy is in [files/strata-rpi5-xrdp-wrapper.sh](files/strata-rpi5-xrdp-wrapper.sh):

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

- `STRATA_FORCE_CPU=1` overrides detection and forces the CPU path.
- Wayland sessions are untouched.
- X11 sessions with DRI3 keep the hardware Vulkan path.
- If invoking `/usr/bin/strata` directly outside `~/.local/bin` `PATH`, export the two `VK_*` variables manually for xrdp.

## Suggested upstream improvements

1. **Auto-detect missing DRI3 on X11** in Rune's startup and avoid the Vulkan/llvmpipe swapchain path (fall back to `CpuPainter`) rather than requiring users to hide Vulkan ICDs.
2. **Let transparent windows honor `CpuFirst::Only`** or allow a CPU-only switch (`RUNE_GPU_BACKEND=none` / explicit CPU renderer) when only a software Vulkan adapter (`llvmpipe`/`lavapipe`) is available and no hardware Vulkan presentation is possible.
3. **Document `RUNE_CPU_FIRST=only` transparent-window caveat** in Rune/Strata troubleshooting docs, especially for xrdp/remote X11 sessions.
4. Optional: consider compiling `gles` or providing a runtime fallback so `WGPU_BACKEND=gl`/`RUNE_GPU_BACKEND=gl` works as users expect; note that on xrdp without DRI3, direct CPU rendering is likely the most reliable fallback.

## Verification commands

```sh
xdpyinfo -display "$DISPLAY" | grep DRI3 || echo "no DRI3 extension"
RUNE_GPU_LOG=1 strata 2>strata-debug.log
grep -E 'rune: (no GPU|the GPU is software|window presented)' strata-debug.log
pgrep -a -x strata
```

For full rpi5 launch environment documentation see [docs/RPI5_LAUNCH_ENVIRONMENT.md](../docs/RPI5_LAUNCH_ENVIRONMENT.md).
