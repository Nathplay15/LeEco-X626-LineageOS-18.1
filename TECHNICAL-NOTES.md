# Technical notes and project journal

## Why Android 11, and why not newer

The X626 shipped with Android 6 on a Helio X20 (MT6797). It is
non-Treble, its kernel generation is 3.18, and its MediaTek blobs date
from the Android 6/7 era. Community work for years stopped at
LineageOS 14.1 (Android 7.1.2). In December 2026 a community
LineageOS 18.1 base for the sibling X620 appeared (device, vendor,
hardware and 3.18.140 kernel trees by
[xiexgxgxgxg](https://github.com/xiexgxgxgxg)), which made Android 11
the realistic target. Android 10 was the initial goal; Android 11
turned out to be the simpler path because the base already existed.

Android 12+ is not realistic on this hardware:

- Kernel 3.18 lacks interfaces newer Android versions expect.
- The closed MediaTek blobs were built for Android 6/7 and kernel 3.18;
  a newer MediaTek kernel does not contain MT6797 drivers, and mainline
  MT6797 support is far too partial for a usable phone.
- The device is non-Treble, so there is no vendor interface boundary to
  lean on.
- Reverse-engineering the drivers is theoretically possible and
  practically a multi-year team effort, with redistribution problems on
  top. That is why the community abandoned these chips.

For contrast, a Redmi 4X runs much newer Android because Qualcomm
Snapdragon 435 support stayed open and community kernel ports plus
Treble exist. MediaTek Helio X20 never got that treatment. Android 11
on this chip is already the exploit.

## Base characteristics

- Kernel config `S2pro_defconfig`, DTB `S7_3g`; binder/hwbinder/
  vndbinder, ashmem, ION, SELinux, ZRAM with LZ4, Goodix fingerprint.
- No F2FS, exFAT, WireGuard, PSI, BPF or native file-based encryption
  in the inspected config.
- Vendor is integrated into `system`; there is no separate physical
  vendor partition. The boot ramdisk is minimal first-stage init, so
  `fstab.mt6797`, `init.mt6797.rc` and `default.prop` at the system
  partition root are the files actually read at boot — which is what
  makes the small TWRP patches in this repository possible without a
  rebuild.
- Displayed security patch level 2024-02-05, with some later ASB
  backports already present in the lineage-18.1 branch. A targeted
  CVE-2025-48543 (ART) fix was prepared during the project. The patch
  date was never inflated to look newer than the fixes actually applied.

## Build traps that cost real time

- **`lineage.dependencies` is obsolete** in the base and points at an
  old cm-14.1 tree. Following it blindly breaks the sync.
- **Chromium WebView was a Git LFS pointer**, not the real 263 MB APK,
  and the object was missing from the GitHub LFS endpoint; it had to be
  fetched from LineageOS LFS.
- **Pruned CTS broke `protologtool`**: a local stub defined an empty
  `jsonlib` while the real one lived in the pruned CTS tree. Fixed by
  restoring the real Apache-2.0 sources.
- **Build machine memory**: an Android 11 build wants roughly 16 GB RAM;
  the machine used had 7.8 GB. Consequences: `JOBS=2`, linker OOM at
  higher parallelism, metalava heap caps, targeted single-thread
  pre-builds, and soong/kati analysis phases that could be killed
  silently. A full build is possible, slowly, with many restarts.
- **Date change invalidates the build graph**: after midnight, kati
  regenerated the whole configuration on every relaunch
  (`$(shell date ...) was changed`), and that phase exceeded the
  available RAM, killing each relaunch about a minute in. Freezing
  `BUILD_DATETIME`/`BUILD_NUMBER` fixed it.
- **Disk quota vs `df`**: OTA signing failed with "Disk quota exceeded"
  while `df` still showed free space (cell quota). Manual OTA generation
  plus manual signing worked around it — and produced the 0-byte
  `update-binary` incident documented in [INSTALL.md](INSTALL.md).
- **Hosted CI does not fit**: free GitHub runners have enough RAM but
  roughly 14 GB free disk, versus well over 150 GB for tree plus build.
  Larger runners are paid, and pushing proprietary blobs to a hosted
  service raises licensing questions anyway.

## What was tried for performance, and the honest results

- Precompiled framework/system apps (third-party patch, see
  [PATCHES.md](PATCHES.md)): booted fine.
- Codec XML declarations for hardware AVC/VP8/VP9: **do not work**;
  hardware decoding delivers no frames under Android 11 (proven with
  VLC, 2026-12-31).
- Vulkan declaration: impossible, no Vulkan driver in the blobs
  (proven by inspecting `libGLES_mali.so`).
- Stability tuning (ZRAM 2 GB, A72 PPM cap one DVFS step below max,
  fast charging off, dex2oat on A53 cores, eMMC read-ahead): prepared
  as a reversible patch, **untested on device** at publication.
- Overclock/undervolt: rejected. The A72 cluster already runs at its
  factory 2.3 GHz, the phone is thermally limited (one spontaneous
  reboot under load while charging), and the battery is a decade old.
  PPM can cap frequencies below the kernel tables; it cannot raise
  them. A real overclock would mean kernel DVFS/voltage table edits and
  stability testing per step, for heat rather than fluidity: the
  slowness comes from eMMC, dex optimisation, RAM pressure and software
  video decoding, not from CPU frequency.

## Timeline

- 2026-12-27: feasibility audit; Android 11 chosen over Android 10
  because the X620 base existed. Baseline LineageOS 14.1 recorded.
- 2026-12-29: first build produced and verified; full TWRP backup
  including Nvram copied off the phone; flashed (no-assert ZIP, see
  INSTALL.md); LineageOS 18.1 booted on the X626; camera, fingerprint,
  Wi-Fi, sound, microphone, GPS confirmed; legacy-patched MindTheGapps
  gave a working Play Store. A clean X626 build (asserts, model string)
  was dirty-flashed the same evening.
- 2026-12-29 to 2026-12-31: an optimised rebuild (hardware decoding
  declarations, targeted security fix, thermal/ZRAM/dex2oat tuning,
  gesture navigation exposure) was attempted and repeatedly interrupted
  by build-machine restarts and memory limits; it was stopped by
  decision on 2026-12-31 with no final ZIP.
- 2026-12-31: third-party fluidity/security patch and codec patches
  tested; hardware video decoding proven non-functional; Vulkan proven
  impossible; stability patch prepared; project archived and this
  documentation published.

## If someone picks this up again

The valuable next steps, in order: test Bluetooth and SIM/telephony;
test the stability patch; dig into why the OMX/graphics chain delivers
no frames (buffers, gralloc, Android 11 compatibility) if hardware
video matters to you; publish proper device/kernel sources with credits
before distributing any ROM; never integrate GApps into a distributed
ZIP; and keep the Nvram backup warning at the top of any release post.
