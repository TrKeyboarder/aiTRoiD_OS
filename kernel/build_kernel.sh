#!/bin/bash
# Build the PC kernel: Fedora's config + Android's android-base.config + pc.config, with AOSP's clang.
#   device/pc/pc_x86_64/kernel/build_kernel.sh [config|all]   (run from the top of the Lineage tree)
# Output: $KERNEL_OUT (out/kernel-pc): arch/x86/boot/bzImage and modules-install/lib/modules/<release>.
# build_wl.sh adds Broadcom's wl to the modules (extra/wl.ko, signed the same way), build_facetimehd.sh the
# MacBooks' FaceTime HD camera driver (extra/facetimehd.ko), build_vd55g0.sh the Surface Pro 9's IR camera sensor
# driver (extra/vd55g0.ko).
# Modules are signed with the builder's Secure Boot key: $PC_SECUREBOOT_KEYS/pc-secureboot.pem
# (secureboot/make_keys.sh); the build stops when it is missing. build_iso.py signs bzImage itself.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TOP=$(cd "$HERE/../../../.." && pwd)
SIGNING_KEY=$(python3 "$HERE/../secureboot/secureboot.py" kernel-key --top "$TOP")
SRC=${KERNEL_SRC:-$TOP/kernel/pc}
OUT=${KERNEL_OUT:-$TOP/out/kernel-pc}
CLANG=${KERNEL_CLANG:-$TOP/prebuilts/clang/host/linux-x86/clang-r596125/bin}
REQUIRED=${KERNEL_ANDROID_BASE:-$TOP/kernel/configs/b/android-6.12/android-base.config}
# Pick a conservative parallelism from the memory actually available to this build.
# A kernel compile job can use well over 1 GiB; reserve room for the linker, OS and other tools.
# Cgroup limits matter in containers even when the host reports much more RAM.
CPU_COUNT=$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN)
# nproc respects CPU affinity on many hosts, but not every cgroup CPU quota. Apply quota limits explicitly.
if [[ -r /sys/fs/cgroup/cpu.max ]]; then
    read -r CPU_QUOTA CPU_PERIOD < /sys/fs/cgroup/cpu.max
    if [[ $CPU_QUOTA =~ ^[0-9]+$ && $CPU_PERIOD =~ ^[1-9][0-9]*$ ]]; then
        QUOTA_CPUS=$((CPU_QUOTA / CPU_PERIOD))
        (( QUOTA_CPUS < 1 )) && QUOTA_CPUS=1
        (( QUOTA_CPUS < CPU_COUNT )) && CPU_COUNT=$QUOTA_CPUS
    fi
elif [[ -r /sys/fs/cgroup/cpu/cpu.cfs_quota_us && -r /sys/fs/cgroup/cpu/cpu.cfs_period_us ]]; then
    CPU_QUOTA=$(cat /sys/fs/cgroup/cpu/cpu.cfs_quota_us)
    CPU_PERIOD=$(cat /sys/fs/cgroup/cpu/cpu.cfs_period_us)
    if [[ $CPU_QUOTA =~ ^[1-9][0-9]*$ && $CPU_PERIOD =~ ^[1-9][0-9]*$ ]]; then
        QUOTA_CPUS=$((CPU_QUOTA / CPU_PERIOD))
        (( QUOTA_CPUS < 1 )) && QUOTA_CPUS=1
        (( QUOTA_CPUS < CPU_COUNT )) && CPU_COUNT=$QUOTA_CPUS
    fi
fi
# Also respect an explicit cpuset when the container has fewer CPUs assigned than the host.
for CPUSET_FILE in /sys/fs/cgroup/cpuset.cpus.effective /sys/fs/cgroup/cpuset/cpuset.cpus; do
    [[ -r $CPUSET_FILE ]] || continue
    CPUSET=$(cat "$CPUSET_FILE")
    [[ -n $CPUSET ]] || continue
    CPUSET_COUNT=0
    IFS=',' read -ra CPU_RANGES <<< "$CPUSET"
    for CPU_RANGE in "${CPU_RANGES[@]}"; do
        if [[ $CPU_RANGE =~ ^([0-9]+)-([0-9]+)$ ]]; then
            CPUSET_COUNT=$((CPUSET_COUNT + BASH_REMATCH[2] - BASH_REMATCH[1] + 1))
        elif [[ $CPU_RANGE =~ ^[0-9]+$ ]]; then
            CPUSET_COUNT=$((CPUSET_COUNT + 1))
        else
            CPUSET_COUNT=0
            break
        fi
    done
    if (( CPUSET_COUNT > 0 && CPUSET_COUNT < CPU_COUNT )); then
        CPU_COUNT=$CPUSET_COUNT
    fi
    break
done
MEM_AVAILABLE_KB=$(awk '/^MemAvailable:/ { print $2; exit }' /proc/meminfo)
[[ $MEM_AVAILABLE_KB =~ ^[0-9]+$ ]] || MEM_AVAILABLE_KB=$(awk '/^MemTotal:/ { print $2; exit }' /proc/meminfo)
CGROUP_AVAILABLE_KB=
if [[ -r /sys/fs/cgroup/memory.max ]]; then
    CGROUP_MAX=$(cat /sys/fs/cgroup/memory.max)
    CGROUP_CURRENT=$(cat /sys/fs/cgroup/memory.current 2>/dev/null || echo 0)
    if [[ $CGROUP_MAX =~ ^[0-9]+$ && $CGROUP_CURRENT =~ ^[0-9]+$ ]]; then
        CGROUP_AVAILABLE_KB=$(((CGROUP_MAX - CGROUP_CURRENT) / 1024))
        (( CGROUP_AVAILABLE_KB < 0 )) && CGROUP_AVAILABLE_KB=0
    fi
elif [[ -r /sys/fs/cgroup/memory/memory.limit_in_bytes ]]; then
    CGROUP_MAX=$(cat /sys/fs/cgroup/memory/memory.limit_in_bytes)
    CGROUP_CURRENT=$(cat /sys/fs/cgroup/memory/memory.usage_in_bytes 2>/dev/null || echo 0)
    # Ignore the effectively-unlimited sentinel used by cgroup v1.
    if [[ $CGROUP_MAX =~ ^[0-9]+$ && $CGROUP_CURRENT =~ ^[0-9]+$ ]] && (( CGROUP_MAX < 9223372036854771712 )); then
        CGROUP_AVAILABLE_KB=$(((CGROUP_MAX - CGROUP_CURRENT) / 1024))
        (( CGROUP_AVAILABLE_KB < 0 )) && CGROUP_AVAILABLE_KB=0
    fi
fi
if [[ -n $CGROUP_AVAILABLE_KB ]] && (( CGROUP_AVAILABLE_KB < MEM_AVAILABLE_KB )); then
    MEM_AVAILABLE_KB=$CGROUP_AVAILABLE_KB
fi
AUTO_JOBS=$((MEM_AVAILABLE_KB / 3145728)) # one job per 3 GiB available, rounded down
(( AUTO_JOBS < 1 )) && AUTO_JOBS=1
(( AUTO_JOBS > CPU_COUNT )) && AUTO_JOBS=$CPU_COUNT
if [[ -n ${KERNEL_JOBS:-} ]]; then
    [[ $KERNEL_JOBS =~ ^[1-9][0-9]*$ ]] || { echo "KERNEL_JOBS must be a positive integer" >&2; exit 2; }
    JOBS=$KERNEL_JOBS
else
    JOBS=$AUTO_JOBS
fi
# Pass the same resource cap to every out-of-tree driver build invoked below.
export KERNEL_JOBS=$JOBS
echo "kernel: using $JOBS build job(s) (available memory: $((MEM_AVAILABLE_KB / 1024)) MiB; CPUs: $CPU_COUNT)"
# Who built it, as /proc/version and Settings > About show it: the builder's git name as a user name
# (no spaces, lower case), on "lineage-pc".
export KBUILD_BUILD_USER=${KBUILD_BUILD_USER:-$( (git config user.name || id -un) | tr -d ' ' | tr '[:upper:]' '[:lower:]')}
export KBUILD_BUILD_HOST=${KBUILD_BUILD_HOST:-aitroid-pc}
# The release is the version plus CONFIG_LOCALVERSION only: kernel/patches/ leave the tree modified,
# and an unset LOCALVERSION makes setlocalversion append "-dirty".
export LOCALVERSION=
MAKE=(make -C "$SRC" O="$OUT" LLVM=1 PATH="$CLANG:$PATH")

mkdir -p "$OUT"
# Our fixes on top of upstream (kernel/patches/*.patch), in name order. Several change the same lines
# (0008 and 0020-0022 in ov5693.c and ipu-bridge), so "already applied" can't be told patch by patch:
# every file they touch goes back to upstream first, then the whole set is applied again.
OUR_FILES=$(cat "$HERE"/patches/*.patch | git -C "$SRC" apply --numstat | cut -f3 | sort -u)
for file in $OUR_FILES; do
    if git -C "$SRC" cat-file -e "HEAD:$file" 2>/dev/null; then
        git -C "$SRC" checkout -q HEAD -- "$file"
    else
        rm -f "$SRC/$file"
    fi
done
for patch in "$HERE"/patches/*.patch; do
    git -C "$SRC" apply "$patch"
done

SURFACE_ENABLED=${KERNEL_SURFACE:-1}
[[ $SURFACE_ENABLED == 0 || $SURFACE_ENABLED == 1 ]] || { echo "KERNEL_SURFACE must be 0 or 1" >&2; exit 2; }
if [[ $SURFACE_ENABLED == 1 ]]; then
    # Microsoft Surface support from linux-surface (external/linux-surface, our fork of
    # github.com/linux-surface/linux-surface), its patch sets for this kernel version: the IPTS and ITHC
    # touch screens, Marvell Wi-Fi and Bluetooth quirks, the Surface Aggregator's RTC and devices, buttons,
    # Type Cover, shutdown and GPE quirks. They act on Surface hardware only. Left out: secureboot (its NX
    # revert does nothing with CONFIG_EFI_DXE_MEM_ATTRIBUTES, and Android does not hibernate) and cameras
    # (no camera HAL for IPU3, and it changes ACPI device enumeration on every PC).
    SURFACE=${KERNEL_SURFACE_PATCHES:-$TOP/external/linux-surface/patches/7.2}
    SURFACE_SETS=(surface3 mwifiex ath10k ipts ithc surface-sam surface-sam-over-hid surface-button
        surface-typecover surface-shutdown surface-gpe amd-gpio hid-surface)
    SURFACE_FILES=()
    for set in "${SURFACE_SETS[@]}"; do
        found=("$SURFACE"/[0-9][0-9][0-9][0-9]-"$set".patch)
        [[ -f ${found[0]} ]] || { echo "build_kernel: no linux-surface patch set $set in $SURFACE" >&2; exit 1; }
        SURFACE_FILES+=("${found[0]}")
    done
    surface_series() { cat "${SURFACE_FILES[@]}"; }
    # Upstream's copy of each file the series touches, with the whole series on top, in folder $1. Later
    # sets change lines earlier ones changed, which `git apply --reverse --check` cannot follow: the series
    # counts as applied when the source tree's files match these. Our own patches touch none of these files.
    surface_expected() {
        local file
        surface_series | git apply --numstat | cut -f3 | sort -u | while read -r file; do
            git -C "$SRC" cat-file -e "HEAD:$file" 2>/dev/null || continue
            mkdir -p "$1/$(dirname "$file")"
            git -C "$SRC" show "HEAD:$file" > "$1/$file"
        done
        surface_series | (cd "$1" && GIT_CEILING_DIRECTORIES=$(dirname "$1") git apply --whitespace=nowarn)
    }
    surface_applied() {
        local file
        while read -r file; do
            cmp -s "$1/$file" "$SRC/$file" || return 1
        done < <(cd "$1" && find . -type f)
    }
    # Our fixes to files the Surface series adds (kernel/patches-on-surface/*.patch): they cannot go with
    # kernel/patches (those apply first). They come off before the series is checked, and go back on after it.
    ON_SURFACE=("$HERE"/patches-on-surface/*.patch)
    for ((i = ${#ON_SURFACE[@]} - 1; i >= 0; i--)); do
        git -C "$SRC" apply --reverse --check "${ON_SURFACE[i]}" 2>/dev/null &&
            git -C "$SRC" apply --reverse "${ON_SURFACE[i]}"
    done
    EXPECTED=$OUT/surface-patched
    rm -rf "$EXPECTED"
    mkdir -p "$EXPECTED"
    surface_expected "$EXPECTED"
    surface_applied "$EXPECTED" || surface_series | git -C "$SRC" apply --whitespace=nowarn
    rm -rf "$EXPECTED"
    for patch in "${ON_SURFACE[@]}"; do
        git -C "$SRC" apply "$patch"
    done
else
    echo "kernel: Surface patch sets disabled (KERNEL_SURFACE=0)"
    # Remove our Surface-only follow-up patches if a previous full-profile build left them applied.
    ON_SURFACE=("$HERE"/patches-on-surface/*.patch)
    for ((i = ${#ON_SURFACE[@]} - 1; i >= 0; i--)); do
        git -C "$SRC" apply --reverse --check "${ON_SURFACE[i]}" 2>/dev/null &&
            git -C "$SRC" apply --reverse "${ON_SURFACE[i]}"
    done
    # Restore files touched by the upstream Surface series to the kernel checkout's HEAD.
    SURFACE=${KERNEL_SURFACE_PATCHES:-$TOP/external/linux-surface/patches/7.2}
    if [[ -d $SURFACE ]]; then
        SURFACE_SETS=(surface3 mwifiex ath10k ipts ithc surface-sam surface-sam-over-hid surface-button
            surface-typecover surface-shutdown surface-gpe amd-gpio hid-surface)
        SURFACE_FILES=()
        for set in "${SURFACE_SETS[@]}"; do
            found=("$SURFACE"/[0-9][0-9][0-9][0-9]-"$set".patch)
            [[ -f ${found[0]} ]] || { echo "build_kernel: no linux-surface patch set $set in $SURFACE" >&2; exit 1; }
            SURFACE_FILES+=("${found[0]}")
        done
        cat "${SURFACE_FILES[@]}" | git apply --numstat | cut -f3 | sort -u | while read -r file; do
            if git -C "$SRC" cat-file -e "HEAD:$file" 2>/dev/null; then
                git -C "$SRC" checkout -q HEAD -- "$file"
            else
                rm -f "$SRC/$file"
            fi
        done
    fi
fi
python3 "$HERE/kconfig.py" signing "$OUT/signing.config" "$SIGNING_KEY"
# Tuning fragments (kernel/config.d/*.config, in name order), after pc.config: one file per change, so
# each one can be measured and reverted on its own.
FRAGMENTS=()
for fragment in "$HERE"/config.d/*.config; do
    [[ -f $fragment ]] && FRAGMENTS+=("$fragment")
done
python3 "$HERE/kconfig.py" merge "$OUT/.config" "$HERE/fedora-7.2.config" "$REQUIRED" "$HERE/pc.config" \
    "${FRAGMENTS[@]}" "$OUT/signing.config"
env PATH="$CLANG:$PATH" "${MAKE[@]}" olddefconfig >/dev/null
python3 "$HERE/kconfig.py" check "$REQUIRED" "$OUT/.config" "$HERE/not-applicable.txt"
# Our own fragments too: a dependency can silently turn a =y into =m.
for fragment in "$HERE/pc.config" "${FRAGMENTS[@]}"; do
    python3 "$HERE/kconfig.py" check "$fragment" "$OUT/.config"
done
python3 "$HERE/kconfig.py" check "$OUT/signing.config" "$OUT/.config"
[[ ${1:-all} == config ]] && exit 0
env PATH="$CLANG:$PATH" "${MAKE[@]}" -j"$JOBS" bzImage modules
rm -rf "$OUT/modules-install"
env PATH="$CLANG:$PATH" "${MAKE[@]}" INSTALL_MOD_PATH="$OUT/modules-install" INSTALL_MOD_STRIP=1 modules_install >/dev/null
# Broadcom's wl, out of tree (BCM4352, BCM4360 and the chips b43 has no firmware for): kernel/build_wl.sh.
# KERNEL_WL=0 leaves it out (no network for its download, or no external/broadcom-wl).
[[ ${KERNEL_WL:-1} == 0 ]] || "$HERE/build_wl.sh"
# The FaceTime HD camera of MacBooks (Broadcom 1570), out of tree: kernel/build_facetimehd.sh clones it at a pinned commit.
# KERNEL_FACETIMEHD=0 leaves it out (no network for the clone).
[[ ${KERNEL_FACETIMEHD:-1} == 0 ]] || "$HERE/build_facetimehd.sh"
# ST's VD55G0, the Surface Pro 9's IR camera (ACPI SMO55F0), out of tree: kernel/build_vd55g0.sh clones it at a pinned
# commit. KERNEL_VD55G0=0 leaves it out (no network for the clone).
[[ ${KERNEL_VD55G0:-1} == 0 ]] || "$HERE/build_vd55g0.sh"
echo "kernel: $OUT/arch/x86/boot/bzImage ($("${MAKE[@]}" -s kernelrelease))"
