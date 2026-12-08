#!/system/bin/sh
# The discrete GPU of a hybrid laptop, off when nothing needs it (#189). Runs in post-fs, before the
# composer opens the cards: vga_switcheroo refuses to switch a GPU off while a program holds its card.
# pc.dgpu=on on the kernel command line leaves it all as the firmware has it.

log() { /system/bin/log -t pc-gpu-power "$*"; }

case " $(cat /proc/cmdline) " in
    *" pc.dgpu=on "*) exit 0 ;;
esac

switch=/sys/kernel/debug/vgaswitcheroo/switch

# The PCI address of the GPU that drives a DRM connector, empty when it is not connected.
connected_on() {
    for status in /sys/class/drm/card*-$1-*/status; do
        [ "$(cat "$status" 2>/dev/null)" = connected ] || continue
        basename "$(readlink -f "${status%/status}/device")"
    done
}

# A MacBook with gmux started with apple_gmux.igd=1: its mux sends the panel to the integrated GPU (apple-gmux,
# kernel patch 0024) and the Radeon can go. Without that parameter (the default, as 20261207-1737 never booted
# on a MacBookPro11,5) the Radeon stays the active GPU and nothing is switched. With the panel not on the
# integrated GPU the Radeon goes back to driving it and stays on.
power_off_gmux_gpu() {
    [ -r "$switch" ] || mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null
    [ -r "$switch" ] || return 1
    for tries in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        igd=$(sed -n 's/^[0-9]*:IGD:+:[A-Za-z]*:\(.*\)$/\1/p' "$switch")
        discrete=$(grep -c '^[0-9]*:DIS:' "$switch")
        [ -n "$igd" ] && [ "$discrete" -gt 0 ] && break
        sleep 1
    done
    [ -n "$igd" ] || { log "the integrated GPU is not the active one: the discrete GPU stays on"; return 0; }
    for kind in eDP LVDS; do
        [ "$(connected_on $kind | head -n 1)" = "$igd" ] && panel=1
    done
    if [ -z "$panel" ]; then
        # The panel is dark on the integrated GPU: the discrete one takes it back.
        echo DIS > "$switch"
        log "no panel on the integrated GPU: back to the discrete GPU"
        setprop vendor.pc.dgpu back
        return 0
    fi
    echo OFF > "$switch"
    log "discrete GPU off: $(tr '\n' ' ' < "$switch")"
    setprop vendor.pc.dgpu off
}

# Any other discrete AMD GPU that drives no screen: runtime power management lets amdgpu and radeon
# suspend it (and the bridge above, D3cold) while no program uses it.
allow_idle_gpu_suspend() {
    for gpu in /sys/bus/pci/devices/0000:*; do
        [ "$(cat "$gpu/vendor" 2>/dev/null)" = 0x1002 ] || continue
        case "$(cat "$gpu/class" 2>/dev/null)" in 0x03*) ;; *) continue ;; esac
        [ "$(cat "$gpu/boot_vga" 2>/dev/null)" = 1 ] && continue
        address=${gpu##*/}
        [ -n "$(connected_on eDP | grep -x "$address")" ] && continue
        [ -n "$(for kind in DP HDMI-A DVI-D DVI-I VGA LVDS; do connected_on $kind; done | grep -x "$address")" ] && continue
        echo auto > "$gpu/power/control"
        echo auto > "${gpu%.0}.1/power/control" 2>/dev/null
        bridge=$(readlink -f "$gpu/..")
        [ -w "$bridge/power/control" ] && echo auto > "$bridge/power/control"
        log "$address: runtime power management on"
    done
}

power_off_gmux_gpu
[ "$(getprop vendor.pc.dgpu)" = off ] || allow_idle_gpu_suspend
exit 0
