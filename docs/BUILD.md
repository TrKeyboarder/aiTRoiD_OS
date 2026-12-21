# Build strategy

The build workspace is an Android platform source checkout assembled for aiTRoiD_OS. The
`lineage-24.0` ref is the current Android compatibility/source baseline only; it does not define
aiTRoiD_OS as a fork or determine its project identity. The aiTRoiD_OS PC device tree is at
`device/pc/pc_x86_64`; run the build manager from the checkout root.

## Commands

```sh
python3 device/pc/pc_x86_64/tools/aitroid-build doctor
python3 device/pc/pc_x86_64/tools/aitroid-build kernel
python3 device/pc/pc_x86_64/tools/aitroid-build module pc-bootlog
python3 device/pc/pc_x86_64/tools/aitroid-build system --flavor microg
python3 device/pc/pc_x86_64/tools/aitroid-build iso out/aitroid-test.iso
python3 device/pc/pc_x86_64/tools/aitroid-build release out/aitroid.iso --flavor microg
python3 device/pc/pc_x86_64/tools/aitroid-build kernel --profile generic
python3 device/pc/pc_x86_64/tools/aitroid-build system --flavor microg --profile generic
python3 device/pc/pc_x86_64/tools/aitroid-build release out/aitroid-generic.iso --flavor microg --profile generic
```

- `doctor`: reports available RAM, CPU threads, free disk space, required host tools and existing output trees.
- `kernel`: runs the existing kernel build script and preserves its incremental object directory.
- `module NAME`: selects the product with `lunch` and asks Soong/Ninja to build only that module.
- `system`: builds the selected complete Android product.
- `iso`: packages the already-built kernel and raw `system.img`; it does not rebuild Android.
- `release`: runs kernel, Android product and ISO packaging in sequence.
- `--profile full` (default): keeps Surface/IPTS, Galaxy Book 12 OLED, Intel IPU6 camera,
  Broadcom WL, FaceTime HD and VD55G0 support enabled.
- `--profile generic`: disables those hardware-specific integrations at kernel/product build time.
  Generic builds still retain USB webcam support and the common PC desktop stack.

For a **new generic checkout**, select the manifest groups before the first sync:

```sh
repo init --groups=default,-surface,-galaxybook,-ipu6-camera,-broadcom-wl
repo sync --optimized-fetch --prune -j2
```

Use the normal manifest URL and branch arguments from your existing checkout when running
`repo init`; the line above shows only the group filter. Do not add `--no-tags`: MNN and
libcamera revisions are tag-pinned. The profile flags do not remove already-downloaded projects.
For an existing full checkout, they skip building those components but reclaim no source-tree
disk space. To save download/storage space, use the group filter on a fresh checkout.

The default product is `aitroid_microg-userdebug`. Use `--flavor gapps` to select
`aitroid_gapps-userdebug`. Android build parallelism is capped conservatively at roughly one
job per 3 GiB of currently available memory, bounded by the CPU quota and cpuset exposed by cgroups. Pass `--jobs N`
to override it for `module`, `system` or `release`. The kernel script independently uses
available RAM, cgroup limits and CPU count; `KERNEL_JOBS=N` or `kernel --jobs N` overrides
that calculation. The doctor command flags less than 150 GiB free as low headroom; this is a warning,
not a hard minimum. A full Android build can require hundreds of GiB.

## GPU selection contract

The graphics stack must use one consistent render GPU for buffer allocation and hardware video:

- The minigbm GBM-Mesa allocator selects the render node belonging to the connected internal panel. On a desktop or VM without an internal panel, Codec2 conservatively probes only the first render-node candidate and does not search later GPUs for a codec.
- drm_hwcomposer identifies the GPU driving the internal panel. Displays attached to another GPU use client composition/copy rather than assuming that GPU can scan out the renderer's buffers.
- The PC Codec2 service follows the same render-node choice. If that GPU cannot decode a requested format, the hardware component is not exposed and Android's separate software Codec2 store remains available. It does not silently select a different GPU.
- This policy avoids assuming that a dma-buf allocated by one GPU can be imported by another. On headless systems, minigbm may skip a render node that cannot render in 3D; Codec2 may then expose no hardware decoder rather than risk selecting a different GPU. Multi-GPU cross-device video remains a separate capability that requires explicit import/copy validation.
- The Codec2 output path imports the gralloc buffer and forwards its DRM fourcc, modifier, plane offsets and strides to the VA-API bridge. In the pinned GBM-Mesa minigbm backend, i915 NV12/P010 decoder allocations first try explicit Y/Tile4 tiled R8 backing; other GPUs and the fallback use linear allocations. The bridge preserves explicit modifiers and normalizes `DRM_FORMAT_MOD_INVALID` to `DRM_FORMAT_MOD_LINEAR` for the allocator's implicit linear fallback. This layout contract still needs runtime validation against the actual iHD, radeonsi and other target drivers; same-GPU selection alone does not prove import compatibility.

The source-level selection policy is covered by CI assertions. It is not a substitute for Soong/C++ compilation or runtime tests on hybrid-GPU hardware.

## Incremental-build rules

1. Do not run `make clean`, `m clean`, or delete `out/` during normal development.
2. Keep the Android `out/` tree and `out/kernel-pc` between builds. Ninja and Kbuild use these
   directories for dependency tracking and incremental compilation.
3. Use `module NAME` for a localized Android change. Use `kernel` for kernel-only changes.
   Use `iso` when only the boot image or packaging inputs changed.
4. Use `system` only when framework, product, vendor, policy or other Android image contents
   need rebuilding. A kernel-only change does not require a complete Android build.
5. Keep the selected flavor consistent when building and packaging. The ISO command uses the
   default `out/target/product/pc_x86_64/system.img`; build the intended flavor immediately
   before packaging it.

## Manifest and hardware profiles

The local manifest dependency audit is in [MANIFEST_AUDIT.md](MANIFEST_AUDIT.md). It identifies
which hardware projects can be separated safely and which currently have hard build-time
dependencies. No manifest project is excluded yet; the default checkout retains the current
hardware coverage until profile switches and build checks are implemented.

## Deliberate non-optimizations

The manager does not automatically run `repo sync`, prune source projects, enable ccache,
or delete intermediate files. Hardware-specific features are disabled only when the user
explicitly selects `--profile generic`; the default `full` profile preserves them.

The final ISO size is not a proxy for build workspace size: the source checkout, compiler
toolchains and intermediate object files remain necessary even when the release image is small.
