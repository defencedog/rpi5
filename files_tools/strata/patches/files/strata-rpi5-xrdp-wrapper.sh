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
