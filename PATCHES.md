# TWRP patches

Small, reversible TWRP patches for the installed ROM
(LineageOS 18.1, build incremental `eng.root.20261229.171004`,
`ro.lineage.device=le_x620`). None of them wipes data; none touches
boot, nvram or recovery. Each installer verifies the device and build
incremental before modifying anything, backs up the original files to
`/x626-patch-backup` on the system partition (never overwritten
afterwards), verifies every write, and fails cleanly before changing
anything if its conditions are not met.

**Always take a TWRP backup (Boot + System + Data) and copy it off the
phone before flashing any of these. Flash one ZIP at a time.**

The patches are published here in **source form** (installer scripts and
XML files under `patches/src/`). Reference ZIPs were built from these
sources; their SHA-256 values are listed below so a rebuilt ZIP can be
compared in structure, although ZIP metadata means a rebuild will not
be byte-identical.

## 1. Stability patch — `X626-PATCH-stability.zip`

Reference ZIP SHA-256:
`b5aa8703fe0a47caf3a2d1827f8c2f437838cbb9ce0eeb03179e7fe6163ad9d2`
(1887 bytes). Source: `patches/src/stability-update-binary.sh`.

- **ZRAM 1 GB → 2 GB** (`zramsize=2147483648` in `fstab.mt6797`, lz4
  unchanged). Takes effect at next boot.
- **A72 frequency cap**: appends an init block writing PPM
  `userlimit_max_cpu_freq "2 1859000"` — one stock DVFS step below the
  maximum, stock voltage, no overclock, no undervolt. If the kernel
  refuses the value, init logs it and nothing breaks.
- **eMMC read-ahead 256 KiB** and ZRAM `max_comp_streams 4` on
  `post-fs-data` (the latter may be refused if swap is already active;
  harmless).
- **Fast charging off by default**
  (`persist.sys.le_fast_chrg_enable=0`). Caveat: an already-persisted
  value of `1` on the device wins over the default. Check once with
  `getprop persist.sys.le_fast_chrg_enable` and run
  `setprop persist.sys.le_fast_chrg_enable 0` if needed.
- **dex2oat bounded to the A53 cores** (threads 4, cpu-set 0-5) and
  `pm.dexopt.shared=quicken`, so app installs stop freezing the UI.

The patch is idempotent. **Status at publication: not yet tested on the
device.** The mechanisms were verified against the source tree and the
installer logic was simulated on local copies, but kernel acceptance of
the PPM value and the real-world ZRAM effect on kernel 3.18 are
unproven.

Revert: `X626-PATCH-stability-revert.zip`, SHA-256
`099a3eec63a667d7fb5378fc3a7dfde00b0b29048c86cd34447f490a438c465a`
(995 bytes), source `patches/src/stability-revert-update-binary.sh`.
It restores the four backed-up files; already-persisted props are not
restored.

## 2. Video v2 patch — `X626-PATCH-video-v2.zip`

Reference ZIP SHA-256:
`0f945b83df138c24406c7c6111a09e528b80296bf742ca8ede32dceebdd8616e`
(3169 bytes). Sources: `patches/src/video-v2-update-binary.sh` and
`patches/src/codecs-v2.xml`.

Replaces `system/etc/media_codecs_mediatek_video.xml` with a version
declaring the MediaTek hardware decoders AVC (with the
`wants-NAL-fragments` quirk), VP8 (`OMX.MTK.VIDEO.DECODER.VPX`) and VP9,
up to 1920×1088, with the usual allocate-on-input/output quirks and
adaptive playback.

**Test result (2026-12-31): it does not enable hardware decoding.**
YouTube showed no notable improvement (stutter, audio ahead of the
picture). A local 1080p H.264 file in VLC produced **no image** with
hardware acceleration enabled; disabling hardware acceleration in VLC
restored the software-decoded picture. Conclusion: the closed 2016
OMX/graphics chain does not deliver frames under Android 11, and an XML
declaration cannot fix that. This patch is kept for the record and for
anyone who wants to dig into the HAL; for daily use, the revert below
(software decoding, 480p) is the sane state.

Revert: `X626-PATCH-video-revert.zip`, SHA-256
`b43726fda4e2d8df91032237b18b9b6d7b420b0bd78ef05cef3caa31c871036d`
(2978 bytes), sources `patches/src/video-revert-update-binary.sh` and
`patches/src/codecs-original.xml` (the original XML without declared
AVC/VP8/VP9 decoders).

## 3. Third-party patch tested on the device (not redistributed)

A third-party "fluidity/security" patch (about 190 MB of precompiled
oat/odex/vdex/art files for framework and system apps, debuggable and
adb-root disabled, Dalvik heap tuning, fstab `discard` removal, AV1
software decoder declaration removed) was inspected and flashed on the
test unit and booted fine. It is **not** redistributed here: it is
someone else's precompiled code. It is mentioned only because the
stability patch above was written to coexist with it (its dexopt
`speed` settings are deliberately left untouched).

## Rebuilding the ZIPs from source

Each ZIP has the classic TWRP layout: the installer script as
`META-INF/com/google/android/update-binary`, a dummy
`META-INF/com/google/android/updater-script`, and for the video patches
the XML as `codecs.xml` at the ZIP root. Example for the video v2 patch:

```sh
mkdir -p pkg/META-INF/com/google/android
cp patches/src/video-v2-update-binary.sh pkg/META-INF/com/google/android/update-binary
printf '# dummy\n' > pkg/META-INF/com/google/android/updater-script
cp patches/src/codecs-v2.xml pkg/codecs.xml
cd pkg && zip -r ../X626-PATCH-video-v2.zip . && cd ..
```

Verify before flashing: list the ZIP, confirm `update-binary` is
non-empty, and read the script. That advice is earned — see the 0-byte
installer story in [INSTALL.md](INSTALL.md).
