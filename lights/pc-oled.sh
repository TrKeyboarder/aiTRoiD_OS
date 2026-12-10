#!/vendor/bin/sh
# Brightness of the OLED panel of the Samsung Galaxy Book 12 (SM-W720), from boot (init.pc.rc).
# The panel ignores the backlight class: it takes its brightness and color profile through DisplayPort
# AUX writes. pc-oled-brightness (external/SamsungGalaxyBook12, our fork of Teetoow's) watches the
# brightness file Android writes (the Lights HAL) and sends the value to the panel, again after a
# suspend. It talks to the panel's AUX registers, so it only starts on this model; other PCs leave at once.
#   pc-oled.sh [SYSFS] [TOOL]   (default /sys and /vendor/bin/pc-oled-brightness)
sysfs=${1:-/sys}
tool=${2:-/vendor/bin/pc-oled-brightness}

read -r vendor 2>/dev/null < "$sysfs/class/dmi/id/sys_vendor"
read -r product 2>/dev/null < "$sysfs/class/dmi/id/product_name"
read -r board 2>/dev/null < "$sysfs/class/dmi/id/board_name"

case "$vendor:$product:$board" in
    SAMSUNG*:*W720*:* | SAMSUNG*:"Galaxy Book 12":* | SAMSUNG*:*:*W720*) ;;
    *) exit 0 ;;
esac

[ -x "$tool" ] || exit 0
exec "$tool" watch
