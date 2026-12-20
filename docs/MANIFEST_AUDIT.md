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
| `external/linux-surface` | `kernel/build_kernel.sh` currently requires 12 Surface patch sets and fails if any is missing. | No. | Add an explicit Surface feature switch around patch application, then test generic and Surface kernel configurations. |
| `external/iptsd` | `device.mk` unconditionally packages `iptsd`, `iptsd-check-device`, presets and service files. | No. | Guard the complete package set on source availability or a product feature flag; verify non-Surface boot and Surface touch. |
| `vendor/partner_gms` | Used by the microG edition when `WITH_GMS != true`; the GApps product skips its product include. | Only for a GApps-only checkout. | Add an edition-aware sync profile; do not remove it from the default microG profile. |
| `external/intel-media-driver`, `system/desktop/cros-codecs` | Added for Intel VA-API / desktop video support. | Not yet. | Trace all package and Soong references and add a tested software-video fallback before making either optional. |

### Drivers fetched outside the local manifest

These do not currently add manifest projects:

- FaceTime HD is cloned at a pinned commit by `kernel/build_facetimehd.sh`.
  `KERNEL_FACETIMEHD=0` skips it.
- Surface Pro 9 VD55G0 is cloned at a pinned commit by `kernel/build_vd55g0.sh`.
  `KERNEL_VD55G0=0` skips it.

Their download/build switches should be exposed by the build profile rather than changing their
source pins.

## Safe profile design

The manifest now assigns additive group labels to the three safe candidates:
`galaxybook`, `ipu6-camera`, and `broadcom-wl`. None is marked `notdefault`, so the normal
default sync still includes all three and retains current hardware coverage. The labels only
make them individually excludable in a deliberately selected lightweight sync.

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
2. Extend the build manager with named `full` and `generic` profiles. Keep `full` as the
   default; make `generic` use the safe group exclusions and set `KERNEL_WL=0`.
3. Add a Surface feature switch and make IPTS product packages conditional. Only then add
   `surface` as an excludable group.
4. Audit Intel video packages and the complete app dependency graph before defining more groups.
5. Validate both profiles on a real checkout: `repo list`, product package resolution, kernel
   patch application, Soong/Ninja dependency resolution, and boot/device smoke tests.

## Validation status

This is a source-level dependency audit. No repo sync, Soong build, kernel build, ISO build, or
hardware test was run as part of this audit. The local Aki environment bootstrap could not be
loaded in this session, so the repository was inspected through the connected GitHub source view.
