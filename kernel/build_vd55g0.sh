#!/bin/bash
# Build ST's VD55G0 sensor driver, the Windows Hello IR camera of the Surface Pro 9 (ACPI SMO55F0, I2C 0x60, one
# CSI-2 lane behind the IPU6), against the PC kernel and install it with the in-tree modules.
#   device/pc/pc_x86_64/kernel/build_vd55g0.sh   (run from the top of the Lineage tree, after build_kernel.sh built
#                                                 the kernel: it needs $KERNEL_OUT's .config and Module.symvers)
# The driver is STMicroelectronics/vd55g0-linux-driver (GPL-2.0, STMicroelectronics), cloned from our fork
# mateusseiboth/vd55g0-linux-driver at the commit pinned below; changes of ours go in that fork, with credit to
# upstream. The fork's surface-pro-9 branch adds XCraftTM's Surface changes (#228: ACPI match, INT3472's supply
# names, the IR emitter on the sensor's GPIO1, RAW10 by default) and waits for ipu-bridge's endpoint. ipu-bridge
# learns the sensor in kernel/patches/0029.
# Output: $KERNEL_OUT/modules-install/lib/modules/<release>/extra/vd55g0.ko, signed like the other modules.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TOP=$(cd "$HERE/../../../.." && pwd)
SRC=${KERNEL_SRC:-$TOP/kernel/pc}
OUT=${KERNEL_OUT:-$TOP/out/kernel-pc}
CLANG=${KERNEL_CLANG:-$TOP/prebuilts/clang/host/linux-x86/clang-r596125/bin}
JOBS=${KERNEL_JOBS:-$(nproc)}
URL=${VD55G0_URL:-https://github.com/mateusseiboth/vd55g0-linux-driver.git}
# surface-pro-9 of 2026-12-08: ST's master a05627b plus the Surface Pro 9 changes.
COMMIT=1829e32246706909eaf09722ab2381ae37b96590
# As in build_kernel.sh: an unset LOCALVERSION makes the release end in "-dirty".
export LOCALVERSION=
WORK=$OUT/vd55g0
INSTALL=${VD55G0_INSTALL_ROOT:-$OUT/modules-install}
MAKE=(make -C "$SRC" O="$OUT" LLVM=1 PATH="$CLANG:$PATH")

fail() { echo "build_vd55g0: $*" >&2; exit 1; }

fetchSource() {
    mkdir -p "$WORK"
    [[ -d $WORK/git ]] || git clone -q --no-checkout "$URL" "$WORK/git"
    git -C "$WORK/git" cat-file -e "$COMMIT^{commit}" 2>/dev/null || git -C "$WORK/git" fetch -q origin
    git -C "$WORK/git" cat-file -e "$COMMIT^{commit}" 2>/dev/null || fail "$COMMIT is not in $URL"
}

extractSource() {
    rm -rf "$WORK/src"
    mkdir -p "$WORK/src"
    git -C "$WORK/git" archive "$COMMIT" | tar x -C "$WORK/src"
}

[[ -f $OUT/Module.symvers ]] || fail "no kernel build in $OUT: run build_kernel.sh first"
fetchSource
extractSource
env PATH="$CLANG:$PATH" "${MAKE[@]}" M="$WORK/src" -j"$JOBS" modules
# modules_install strips and signs (CONFIG_MODULE_SIG_ALL) and runs depmod: the ACPI alias joins modules.alias, so
# ueventd loads it when the SMO55F0 I2C device appears.
env PATH="$CLANG:$PATH" "${MAKE[@]}" M="$WORK/src" INSTALL_MOD_PATH="$INSTALL" INSTALL_MOD_STRIP=1 \
    INSTALL_MOD_DIR=extra modules_install >/dev/null
RELEASE=$("${MAKE[@]}" -s kernelrelease)
echo "vd55g0: $INSTALL/lib/modules/$RELEASE/extra/vd55g0.ko"
