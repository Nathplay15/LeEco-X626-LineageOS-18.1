# LeEco X626 — LineageOS 18.1 documentation and patches

Documentation and small TWRP patches from a December 2026 experiment:
running **LineageOS 18.1 (Android 11)** on a **LeEco Le 2 Pro (X626)**,
a 2016 phone that shipped with Android 6 and was never expected to go
anywhere near Android 11.

> **This repository does not distribute a ROM.** There is no ROM ZIP, no
> proprietary MediaTek blob and no Google apps package here, for licensing
> and size reasons. What is published is the honest record of what was
> built, what was proven on real hardware, what does not work, and the
> small reversible patches that came out of it.

> **Project status: archived.** The experiment was stopped on 2026-12-31.
> This documentation is published for the community; no support, updates
> or new builds are promised.

## Device

| Item | Value |
|---|---|
| Device | LeEco Le 2 Pro (X626), 32 GB |
| SoC | MediaTek Helio X20 (MT6797), 2× Cortex-A72 + 8× Cortex-A53 |
| RAM | 4 GB |
| GPU | Mali-T880 (OpenGL ES 3.1, no Vulkan driver — see below) |
| Kernel | Linux 3.18.140 (community tree) |
| Treble | No. Vendor is integrated into the system partition |
| Recovery used | TWRP 3.0.2-0 (2017 era) |
| Android | 11 (LineageOS 18.1), security patch level displayed: 2024-02-05 |

## Credits — this is a port and validation, not work from scratch

Almost all of the hard work is someone else's:

- **[xiexgxgxgxg](https://github.com/xiexgxgxgxg)** — the community
  LineageOS 18.1 base for the sibling **X620**: device tree, vendor tree,
  hardware/HAL compatibility work, the 3.18.140 kernel tree and a
  TWRP 3.7 tree, published in December 2026. Without that base, none of
  this exists.
- **LineageOS** — the ROM itself.
- **MindTheGapps** — the optional Google apps package (installed
  separately, never integrated into the ROM).

What was done here: building that X620 base, adapting it to the X626
(OTA asserts including `le_x626`, model string "Le 2 Pro (X626)"),
flashing it on a real X626, testing it, and writing down the results —
including the failures.

## What was proven on a real X626 (2026-12-29)

- Boots LineageOS 18.1 to the setup wizard and runs normally.
- Camera works.
- Fingerprint reader works.
- Buttons, charging with LED, Wi-Fi, sound, microphone all work.
- GPS works (tested with Google Maps).
- Play Store works after installing a legacy-patched MindTheGapps
  (see [INSTALL.md](INSTALL.md)).
- Gesture navigation works. Trick: on this capacitive-button device the
  gesture option is hidden until you first enable the on-screen
  navigation buttons elsewhere in Settings; the gesture option then
  appears.

## Known limits (proven, not speculation)

- **App installs are very slow** (2016 eMMC + Android 11 dex
  optimisation). This is the single biggest daily-life annoyance.
- **Hardware video decoding does not work.** YouTube is acceptable at
  480p and unusable at 720p/1080p (stutter, audio ahead of lips).
  Declaring the MediaTek AVC/VP8/VP9 hardware decoders in
  `media_codecs_mediatek_video.xml` does not fix it: tested 2026-12-31
  with VLC and a local 1080p Big Buck Bunny file, hardware acceleration
  produced no image at all, and disabling it restored the (slow)
  software-decoded picture. The problem sits in the closed 2016
  graphics/OMX chain, not in the XML declaration. See
  [PATCHES.md](PATCHES.md).
- **Vulkan is impossible** with the shipped blobs: there is no
  `hw/vulkan.*.so`, and `libGLES_mali.so` (Android 6/7 era) contains no
  Vulkan symbols. The Mali-T880 silicon supports Vulkan 1.0; the driver
  delivered for this phone does not. OpenGL ES 3.1 only.
- One spontaneous reboot was observed while charging during a large
  app install (thermal/memory pressure is the likely cause).
- Overclocking was considered and **rejected**: the A72 cores already run
  at their factory 2.3 GHz, the phone is thermally limited, and the
  battery is a decade old. No overclock or undervolt was applied.
- The displayed security patch level is 2024-02-05. Targeted critical
  fixes can be cherry-picked, but complete monthly bulletins are not
  realistic on this base, and the 3.18 kernel plus closed blobs keep
  their flaws. Do not use this ROM for sensitive banking and do not
  expect Play Integrity to pass.

## Never tested

Bluetooth, SIM / calls / SMS / mobile data, long-term standby and
battery life, USB data and tethering, Wi-Fi hotspot, VoLTE/IMS,
Widevine level. Nobody should claim these work; they were simply not
exercised on the test unit.

## Contents of this repository

- [INSTALL.md](INSTALL.md) — installation guide and the traps that cost
  real time (assert failure, legacy GApps installer, backup rules).
- [PATCHES.md](PATCHES.md) — the TWRP patches, what each one does, their
  SHA-256, how to rebuild the ZIPs from the included sources, and the
  honest test results.
- [TECHNICAL-NOTES.md](TECHNICAL-NOTES.md) — build traps, why Android 12+
  is not realistic on this hardware, and the project journal.
- `patches/src/` — installer scripts and codec XML files, in source form.

## License

The documentation and the patch scripts in this repository are released
under the [MIT License](LICENSE). That license covers **only** the
original material here. It does not cover LineageOS, the X620 community
trees, MindTheGapps, or any proprietary MediaTek/LeEco blob, which
remain under their own terms and are not redistributed here.
