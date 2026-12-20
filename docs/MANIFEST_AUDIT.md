# Manifest dependency audit

This audit covers the projects added by `local_manifest.xml` and the product/kernel references
in `device.mk`, `BoardConfig.mk`, `patches/apply.sh`, and the kernel build scripts.

It is intentionally an audit, not a manifest change. No project is excluded from the default
checkout until the corresponding build references are conditional and a full-profile build has
been checked.

## Findings

### Core desktop and system projects

These are part of the current base product and must remain in the default profile:

- `external/drm_hwcomposer`, `external/minigbm`: DRM composition and Mesa GBM allocator.
- `glodroid/aospext`: builds Mesa and other Meson-based platform components; BoardConfig enables
  its Mesa build unconditionally.
- `frameworks/base`, `frameworks/native`, `packages/modules/Connectivity`,
  `packages/apps/Launcher3`, `packages/apps/Settings`, `packages/modules/adb`,
  `packages/apps/SetupWizard`, and `vendor/pc/ui`: PC desktop framework, display behavior,
  connectivity, launcher, settings, login and setup.
- The `packages/apps/Pc*` projects currently named by the product makefiles: installer,
  terminal/containerd, Wayland, clocks, task manager, diagnostics, key mapper, text editor,
  viewer, files, print, disks, ad blocking, root, network, clipboard, login, phone link and
  remote desktop. These are not optional merely because they are separate applications: the
  current product explicitly packages them.
- `external/jsch` and `external/apache-commons-net`: network-share protocols used by the
  Files feature.
- `external/freerdp`: server library for the packaged remote-desktop feature.
- `external/MNN`: source dependency for the on-device inference engine. Its revision is the
  immutable tag `refs/tags/3.6.2`; do not apply a blanket no-tags policy.
- `device/pc/pc_x86_64`: the device tree itself; never profile this out.

### Conditional or hardware-specific candidates

| Project | Current dependency | Safe to exclude now? | Required preparation |
| --- | --- | --- | --- |
| `external/SamsungGalaxyBook12` | Its Android.bp is added by the patch helper; `device.mk` adds `pc-oled-brightness` only when that Android.bp exists. | Yes, for builds that do not target Galaxy Book 12. | Put the project in a `galaxybook` group; keep the existing wildcard guard. |
| `external/libcamera-upstream` | Both BoardConfig and device product make it conditional on the source tree existing. It enables the IPU6/SoftISP camera stack. | Yes, if IPU6 camera support is not requested. | Put it in a `ipu6-camera` group. Keep `aospext` in core because Mesa still needs it. |
| `external/broadcom-wl` | `kernel/build_wl.sh` consumes its patches. The parent kernel script already supports `KERNEL_WL=0`; the license copy is wildcard-based. | Yes, when Broadcom STA devices are not needed. | Put it in a `broadcom-wl` group and make the profile set `KERNEL_WL=0`. |
| `external/linux-surface` | Supplies the 12 Surface patch sets used by the kernel build. | Yes, with `--profile generic`. | The kernel script now supports `KERNEL_SURFACE=0`; the full profile still requires all 12 patch sets. |
| `external/iptsd` | Supplies the IPTS touch service and presets. | Yes, with `--profile generic`. | Product packages and Type Cover helpers are now gated by `PC_ENABLE_SURFACE`; the full profile keeps them enabled. |
| `vendor/partner_gms` | Used by the microG edition when `WITH_GMS != true`; the GApps product skips its product include. | Only for a GApps-only checkout. | Add an edition-aware sync profile; do not remove it from the default microG profile. |
| `external/intel-media-driver`, `system/desktop/cros-codecs` | Added for Intel VA-API / desktop video support. | Not yet. | Trace all package and Soong references and add a tested software-video fallback before making either optional. |

### Drivers fetched outside the local manifest

These do not currently add manifest projects:

- FaceTime HD is cloned at a pinned commit by `kernel/build_facetimehd.sh`.
  `KERNEL_FACETIMEHD=0` skips it.
- Surface Pro 9 VD55G0 is cloned at a pinned commit by `kernel/build_vd55g0.sh`.
  `KERNEL_VD55G0=0` skips it.

The `generic` profile now sets `KERNEL_FACETIMEHD=0` and `KERNEL_VD55G0=0`, avoiding
their clone/build steps without changing pinned source revisions.

The patch applicator also skips patch directories for these optional hardware projects when the
project checkout is absent, while still failing for a missing required patch target.

## Safe profile design

The manifest now assigns additive group labels to four hardware groups:
`surface`, `galaxybook`, `ipu6-camera`, and `broadcom-wl`. None is marked `notdefault`,
so the normal default sync still includes all four and retains current hardware coverage. The
labels only make them excludable in a deliberately selected generic checkout.

The manifest can retain the complete hardware-support default while offering smaller explicit
profiles. A project assigned an additional feature group still belongs to the implicit `default`
group unless it is marked `notdefault`. A lightweight checkout can select an exclusion list at
initialization, for example `repo init --groups=default,-galaxybook,-ipu6-camera,-broadcom-wl`,
then run `repo sync`. The ordinary default initialization keeps all current hardware projects.

Do not mark Surface or IPTS projects as excluded until the two build-time hard dependencies above
have been made conditional. Do not exclude the Intel media projects until a fallback is verified.
Do not use `--no-tags`: MNN and libcamera use tag revisions.

A group-filtered sync does not reclaim disk space from projects already present in an existing
checkout. It reduces downloads for a fresh or deliberately pruned checkout; removing existing
worktrees must be a separate, explicit operation.

## Recommended implementation order

1. Add the three safe feature groups: `galaxybook`, `ipu6-camera`, and `broadcom-wl`.
2. The build manager now exposes `full` and `generic` profiles. `full` is the default;
   `generic` disables Surface, Galaxy Book 12, IPU6, Broadcom WL, FaceTime HD and VD55G0 builds.
3. The Surface kernel patch switch and IPTS/Type Cover product gates are implemented. The
   `surface` manifest group is now available for fresh generic checkouts.
4. Audit Intel video packages and the complete app dependency graph before defining more groups.
5. Validate both profiles on a real checkout: `repo list`, product package resolution, kernel
   patch application, Soong/Ninja dependency resolution, and boot/device smoke tests.

## Validation status

The profile switches and manifest groups have been inspected at source level. No repo sync,
Soong build, kernel build, ISO build, shell syntax check, Python compile check, or hardware test
was run in this session. The local Aki environment bootstrap could not be loaded, so repository
changes were made through the connected GitHub source view. Full-profile and generic-profile
builds still need validation on a real Android checkout.
