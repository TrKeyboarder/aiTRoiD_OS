#!/system/bin/sh
# The Play Store out of the headless system user (user 0), on installs made before it was left out
# (preinstalled-packages-pc.xml does it for new installs and new users; init.pc.rc, at boot). User 0 has
# no screen, so its Play Store is never in the foreground, and the Play Store updates itself (a new
# language, #123) only from the foreground: the update failed and started again forever.

[ "$(getprop ro.fw.mu.headless_system_user)" = true ] || exit 0
pm list packages --user 0 com.android.vending | grep -qx 'package:com.android.vending' || exit 0
pm uninstall --user 0 com.android.vending > /dev/kmsg 2>&1
