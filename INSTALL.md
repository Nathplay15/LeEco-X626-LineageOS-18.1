# Installation notes (X626, LineageOS 18.1)

These notes describe how LineageOS 18.1 was installed and validated on
one LeEco X626 (32 GB) in December 2026. They are a record, not a
guarantee: flashing anything can brick a phone, and this project is
archived with no support promised.

**No ROM ZIP is distributed in this repository.** The build used was
compiled from the community X620 LineageOS 18.1 trees by
[xiexgxgxgxg](https://github.com/xiexgxgxgxg) (device, vendor, hardware
and kernel), adapted for the X626 with OTA asserts covering `le_x626`
and the model string "Le 2 Pro (X626)". The internal codename stayed
`le_x620`; renaming it would break device tree, vendor and kernel paths.

## Before anything: backup

1. Bootloader must be unlocked.
2. Recovery used here: **TWRP 3.0.2-0**. A community TWRP 3.7 tree exists
   but was never flashed on the test unit; the old recovery is the known
   return path.
3. **Full TWRP backup first, including the Nvram partition**, and copy
   the backup off the phone (PC and ideally a second location). Nvram
   holds radio calibration and device identity; losing it can permanently
   break telephony and Wi-Fi MAC. A backup that only exists on the phone
   does not protect you.
4. Baseline worth preserving: the test unit came from a fully working
   unofficial LineageOS 14.1 (2017-12-24 build, kernel 3.18.22+). That
   backed-up state is the way back.

## Wipe and flash

- In TWRP, wipe **Dalvik/ART Cache, Cache, Data, System**.
  Do **not** wipe internal storage (your ZIPs and backup live there).
- Keep the phone plugged in.
- Install the ROM ZIP, check the result screen, then reboot.

### Trap: assert failure E3004

The stock OTA assert expects `le_x6,le_x620,Le_X620,x620`, but the old
TWRP 3.0.2 on this device reports an **empty** `ro.product.device`
("this device is ."), so installation refuses with error E3004 even for
a correct ZIP. Workarounds, in order of preference:

1. A recovery that reports a proper device name (untested here), or
2. a copy of the ZIP with only the assert line removed from
   `META-INF/com/google/android/updater-script`.

If you remove asserts, you take over the check the assert was doing:
verify the ZIP really is for this device family before flashing.

### Trap: verify the installer binary, not just the hash

One build produced during this project had a **0-byte
`META-INF/com/google/android/update-binary`** after manual OTA packaging
under disk-quota pressure. Its SHA-256 was perfectly consistent and
TWRP still failed instantly with error 255. Always list the ZIP contents
and confirm the installer binary is present and non-empty before
flashing — and before blaming your recovery settings.

## Google apps (optional, separate)

The ROM contains no Google apps. MindTheGapps 11 arm64 was used, but
the stock package fails in TWRP 3.0.2 with "Could not mount
/mnt/system". Two legacy assumptions had to be patched in its installer:

- it looks for partitions under `/dev/block/bootdevice/by-name`, while
  this MediaTek device uses
  `/dev/block/platform/mtk-msdc.0/11230000.msdc0/by-name`;
- it assumes a system-as-root layout (`/mnt/system/system`), while this
  build has `build.prop` at the system partition root.

With those two fixes, flashing after wiping Dalvik/Cache/Data (not
System, not internal storage) worked, and the Play Store was usable.
Expect the bundled Play Store to be old and to self-update slowly on
first boot; leave the phone plugged in on Wi-Fi and let it finish.

GApps are never integrated into the ROM here: Google does not license
redistribution that way, and the Play Store updates itself anyway.

## First boot expectations

- First boot and background optimisation take a long time. Install large
  apps one at a time, preferably not while charging, phone in open air:
  one spontaneous reboot was observed under exactly that load.
- YouTube: set 480p as default. 720p/1080p is software-decoded and
  unusable; hardware decoding does not work on this base (see README).
- Gesture navigation: enable the on-screen navigation buttons first,
  then the gesture option appears in Settings.

## Hard warnings

- **Never use SP Flash Tool "format all"** or anything that erases
  NVRAM/calibration partitions.
- **Never flash preloader/LK from another variant.** X620 firmware is
  close but not identical; a mirrored display on X626 has been reported
  with wrong-variant firmware.
- Community reports warn that **`fastboot reboot` can relock the
  bootloader** on this device. After any fastboot operation, reboot
  manually or from recovery by a validated procedure.
- Do not use Snapdragon X52x or other MT6797 recoveries/kernels/DTBs.
- Critical partitions to protect include `nvram`, `nvdata`, `nvcfg`,
  `protect1`, `protect2`, `proinfo`, `persist`, `frp`,
  `letvfingerprint`, `seccfg`, `tee1`, `tee2`, `lk`, `lk2`, `boot`,
  `recovery` and the modem partitions. A standard TWRP backup covers
  only some of them.
