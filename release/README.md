# Release assets (not tracked in Git)

The ROM binaries are not stored in Git. Local build outputs are kept under
`~/android/patched-23.2-final/` and `~/android/patched-23.2-flashlight/` on the
build host. This file records the assets that are suitable for a GitHub Release
and their SHA-256 sums.

## Recommended assets

| Asset | Size | SHA-256 |
|---|---:|---|
| `lineage-23.2-20261226-UNOFFICIAL-pearl.zip` | 1.8 GB | `de454fc604810c049541e7461be2cb9d6133c6fc7fc1a91061e0f45aeb938a0e` |
| `boot.img` | 64 MB | `ee19324d9fddbc9a3973e3423f6c1ceeff31fef25411d40c12e35ca03e72682c` |
| `vendor_boot.img` | 64 MB | `0bbfe9f082c46114b98e2d4593307934e308b4dd91a0501a2407af0ef7e707db` |
| `dtbo.img` | 32 MB | `dbc8f42ed1cd6704521d609c5bfc3db71f28bc07a0a54ca8dd0e9aa40ee944c9` |
| `vbmeta.img` | 64 KB | `9f89d46a26018c9b12fa13a7671bf8d33fb69d54916553d4555b926fbcf7b355` |
| `super_empty.img` | 5.2 KB | `2e4244a42c25a6ad058e8a893c9e547261fac59adb0c1ebc6f84c7bd8b629027` |
| `system_ext.img` (2026-12-28 flashlight hotfix) | 441 MB | `3f47a727f77d6b5d303ff3501239d61503272b8ea008e371c8efbbeb97b83a57` |

The checksum file mirroring this table is `SHA256SUMS`.

## Important flashing notes

- The base **20261226** OTA and images **do not contain the 2026-12-28
  flashlight fix**. The fix was built separately as `system_ext.img` and has
  been flashed/tested on the device.
- To reproduce the tested device state, flash the base 20261226 images (or OTA)
  and then flash `system_ext.img` to the `system_ext` partition in fastbootd.
- The `system_ext` hotfix was built with the correct
  `lineage_pearl-trunk_staging-userdebug` target. Do not flash the experimental
  `patched-23.2` images (the earlier static-libc bootloop build) or the
  `patched-23.2-final` duplicate OTA copy.
- The `super_empty.img` file is included for completeness; the final tested
  flash pass did not run `wipe-super`.
- A full OTA containing both the Neko features and the flashlight fix has not
  been generated for this snapshot. Rebuilding with the included flashlight
  patch will produce one.

## Redistribution

The base ROM contains LineageOS and Xiaomi/MediaTek device/vendor material.
Check the applicable licenses and redistribution terms for your release. This
Git repository intentionally contains only patches, scripts, and documentation,
not vendor blobs or ROM images.
