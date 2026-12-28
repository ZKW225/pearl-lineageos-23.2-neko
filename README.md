# LineageOS 23.2 for Redmi Note 12T Pro (pearl) — Neko porting overlay

Unofficial, experimental porting notes and patch overlay for **LineageOS 23.2**
(Android 16 / SDK 36) on the **Redmi Note 12T Pro** (`pearl`, MT6895 /
Dimensity 8200-Ultra, model 23054RA19C).

This repository is **not** a complete Android source tree, an installable ROM,
or a collection of proprietary device blobs. It contains the deltas, scripts,
manifests, and test records used for this port.

Repository: <https://github.com/ZKW225/pearl-lineageos-23.2-neko>
Releases: <https://github.com/ZKW225/pearl-lineageos-23.2-neko/releases>

> Status: personal/experimental bring-up. Test results below are for one device
> and one build combination. Read the known limitations before flashing.

## Highlights

- Neko feature port:
  - TEE soft emulation / attestation controls (`TEE Soft Emulate` settings,
    bootloader-property spoof, optional keybox import).
  - Hide LineageOS traces, including per-app visibility switches and Play
    Store install-source spoof controls.
  - Memory-safety compatibility mode: mimalloc plus per-app Scudo selection,
    with the static-libc boot-ramdisk fix.
- LineageOS 23.2 pearl baseline fixes (vendor-available libraries and MTK
  sepolicy adjustments).
- Quick Settings flashlight fix:
  - Automatic retry when the camera provider is not ready at SystemUI startup.
  - Binary torch devices now toggle on a main tile click.
- Optional device extras are documented separately; they are not part of the
  ROM image: microG, Google Photos, a community GCam/AGC build, and FlClash.

## Verified state

Final patched build **23.2-20261226-UNOFFICIAL-pearl** plus the
**2026-12-28 system_ext flashlight hotfix** has been built and tested:

- Boots to system; `sys.boot_completed=1`.
- Neko TEE bootloader-property spoof verified (`ro.boot.verifiedbootstate`
  changes after toggling the settings switch). Attestation-chain simulation
  requires an imported keybox; no Google-trusted keybox is bundled.
- Hide features verified in the Settings UI (visibility and install-source
  switches); no end-to-end detection-app or real Play Store test was run.
- Memory compatibility mode exposed for native apps and injected into
  `platform_compat`; runtime environment was not directly readable via ADB.
- Camera, audio, fingerprint, and calls were user-verified on 2026-12-27.
- Flashlight tile was user-verified to turn on the LED on 2026-12-28.
- Combined fastboot package keep-data script (`./flash_all.sh`) was run
  end-to-end on 2026-12-29: all images flashed, the device booted with data
  preserved, and the flashlight tile toggled the LED on/off after reboot.
- `fastboot reboot recovery` from fastbootd was verified on 2026-12-29 to
  enter Lineage recovery. Recovery ADB is `unauthorized` on this build, so
  formatting data and rebooting from recovery are manual steps.
- SIM1 registers on 5G NR_SA; IMS data-call/VoLTE and mobile-data behavior are
  not fully verified (IMS `SETUP_DATA_CALL` retries were observed).

The full evidence, including failures and intermediate bootloop debugging, is in
[`porting/TEST-RECORD.md`](porting/TEST-RECORD.md).

### Known limitations

- `adb root` does not work in this userdebug build: LineageOS
  `PRODUCT_NOT_DEBUGGABLE_IN_USERDEBUG` leaves `ro.debuggable=0`, so the TEE
  helper's adb-root service is not started.
- TEE `Generate` mode is a placeholder; a keybox is required to exercise the
  attestation chain. No keybox is included.
- The base **20261226** Recovery OTA does not contain the flashlight fix. The
  fix is included in the combined fastboot package
  (`pearl-lineageos-23.2-neko-fastboot-20261228.tar.xz`, built from the
  20261226 base images plus the 20261228 `system_ext.img`). A new Recovery OTA
  containing the fix has not been built.
- AGC/GCam extras have their own limitations. The 2023 community AGC 8.4 configs
  caused black preview on this Android 16 build, and its preview frame rate is
  worse than the stock camera. See
  [`porting/DEVICE-EXTRAS.md`](porting/DEVICE-EXTRAS.md).
- The project is not Play Integrity certified and is not affiliated with
  Xiaomi, Google, or LineageOS.

## Repository layout

| Path | Contents |
|---|---|
| `porting/` | Build scripts, the Neko/hide/memory patch sets, adapted patches, and detailed notes |
| `porting/TEST-RECORD.md` | Complete build, flash, and on-device test record |
| `porting/PORTING-NEKO.md` | Bring-up notes, dependencies, conflicts, and suggested apply order |
| `porting/NEKO-COMMITS.md` | Neko group commit map, follow-ups, and the flashlight fix commit |
| `porting/DEVICE-EXTRAS.md` | Optional post-ROM setup notes (microG, GCam/AGC, Google Photos, FlClash) |
| `manifests/` | Local repo manifests for the pearl device trees and the mimalloc project |
| `third_party/neko/` | Upstream Neko README/credits and GPLv3 license |
| `release/` | Release-asset list and SHA-256 sums; binaries are not tracked in Git |
| `release/fastboot/` | Fastboot package scripts, README, and per-image SHA-256 sums |
| `CONTRIBUTORS.md` | Project and upstream contributor credits |
| `LICENSE` | GPL-3.0 (matching the Neko patch license) |

## Building

### Requirements

- A LineageOS 23.2 source tree for `pearl` (Android 16 / SDK 36).
- The pearl device trees, MT6895 vendor projects, kernel/hardware projects, and
  `external/mimalloc` from the local manifests.
- A Linux build host with the normal LineageOS build dependencies. The working
  bring-up used Ubuntu 24.04, 16 threads, and 32 GB RAM; source plus build
  output was about 340 GB.
- Set `ANDROID_SRC` to the LineageOS tree and `REPO_ROOT` to this repository.
  The scripts use `ANDROID_SRC` and locate their own patches relative to
  `porting/`.

### 1. Sync and add local manifests

```bash
export ANDROID_SRC="$HOME/android/lineage-23.2"
export REPO_ROOT="/path/to/pearl-lineageos-23.2-neko"
cd "$ANDROID_SRC"
repo init -u https://github.com/LineageOS/android.git -b lineage-23.2
mkdir -p "$ANDROID_SRC/.repo/local_manifests"
cp "$REPO_ROOT/manifests/pearl.xml" "$REPO_ROOT/manifests/mimalloc.xml" \
   "$ANDROID_SRC/.repo/local_manifests/"
repo sync -c --force-sync --no-clone-bundle --no-tags
```

See [`manifests/README.md`](manifests/README.md) for the included projects and
for notes on the mimalloc repository.

### 2. Apply the baseline fixes and Neko groups

Apply the baseline build fixes listed in
[`porting/baseline-fixes/README.md`](porting/baseline-fixes/README.md), then run
the Neko groups in order:

```bash
export ANDROID_SRC="$HOME/android/lineage-23.2"
export REPO_ROOT="/path/to/pearl-lineageos-23.2-neko"
bash "$REPO_ROOT/porting/apply-neko.sh" tee
bash "$REPO_ROOT/porting/apply-neko.sh" hide
bash "$REPO_ROOT/porting/apply-neko.sh" memory
```

The script requires clean target repositories and commits each change. The
memory group includes the static-libc boot-ramdisk fix. The optional
`check_patch_apply.sh` script performs read-only applicability checks.

### 3. Build

Use the **trunk staging** product target. `breakfast pearl` selected the wrong
release configuration in testing; use the explicit `lunch` command:

```bash
source "$REPO_ROOT/porting/env-23.2.sh"
lunch lineage_pearl-trunk_staging-userdebug
mka bacon -j16
```

Alternatively, `bash porting/build-patched.sh` sources the environment and runs
`mka bacon`. Do not use `set -u` while sourcing `build/envsetup.sh`.

Local signing certs are not in this repository. `porting/make-android-certs.sh`
creates the AOSP test-key copy expected by the device tree at
`$ANDROID_SRC/.android-certs`; these are development keys only.

### 4. Flashlight fix (post-20261226)

The flashlight fix is a standalone `frameworks/base` commit, kept in
[`porting/flashlight-systemui-fix.patch`](porting/flashlight-systemui-fix.patch).
It was built and flashed as a replacement `system_ext.img`:

```bash
git -C "$ANDROID_SRC/frameworks/base" am "$REPO_ROOT/porting/flashlight-systemui-fix.patch"
source "$REPO_ROOT/porting/env-23.2.sh"
lunch lineage_pearl-trunk_staging-userdebug
m systemextimage -j16
```

Flash the resulting `out/target/product/pearl/system_ext.img` to
`system_ext`. A full OTA rebuild would also pick up the fix, but one was not
generated for this snapshot.

## Releases and artifacts

Published release (2026-12-29):
<https://github.com/ZKW225/pearl-lineageos-23.2-neko/releases/tag/v23.2-pearl-neko-20261228>

Large binaries are intentionally excluded from Git. The recommended release is
a single **fastboot line-flash package** assembled from the verified images:

- `pearl-lineageos-23.2-neko-fastboot-20261228.tar.xz` — contains the 14
  images (`boot`, `vendor_boot`, `dtbo`, `vbmeta`, `vbmeta_system`,
  `vbmeta_vendor`, `super_empty`, `system`, `system_ext` with the 2026-12-28
  flashlight fix, `product`, `vendor`, `odm`, `vendor_dlkm`, `odm_dlkm`),
  `flash_all.sh`, `flash_all.bat`, a README, and `SHA256SUMS`.
- This is a **fastboot/fastbootd** package, not a Recovery OTA or MiFlash
  package. It requires an unlocked bootloader, Android SDK platform-tools
  >= 34, and compatible stock firmware; firmware partitions are not included.
- The base Recovery OTA `lineage-23.2-20261226-UNOFFICIAL-pearl.zip` remains
  available as an optional recovery-flash artifact, but it does **not** include
  the flashlight fix.
- No loose image files are released separately; they are inside the fastboot
  archive (per-image hashes are in `release/fastboot/SHA256SUMS`).

Quick use (Linux/macOS; Windows uses `flash_all.bat`):

```bash
tar -xJf pearl-lineageos-23.2-neko-fastboot-20261228.tar.xz
cd pearl-lineageos-23.2-neko-fastboot-20261228
sha256sum -c SHA256SUMS
./flash_all.sh          # keep user data
# ./flash_all.sh --clean  # wipe data; then Factory data reset in recovery
```

The package scripts and README are tracked in
[`release/fastboot/`](release/fastboot/README.md). Archive sizes, SHA-256 sums,
flashing notes, and the reasons the fastboot images differ byte-wise from the
Recovery OTA payload are documented in [`release/README.md`](release/README.md).

> Status note (2026-12-29): the combined fastboot package's keep-data
> `flash_all.sh` was executed end-to-end on the device: all images flashed,
> the device booted with data preserved (same app count and `/sdcard`
> contents), and the flashlight tile toggled the LED on/off after reboot.
> `fastboot reboot recovery` from fastbootd was verified to enter Lineage
> recovery; recovery ADB is `unauthorized`, so formatting and rebooting inside
> recovery are manual steps. The `--clean` mode has not been run as one shot;
> its separate `erase userdata/metadata` + recovery Factory data reset steps
> were verified earlier.

## Documentation

- [`porting/TEST-RECORD.md`](porting/TEST-RECORD.md) — final test record.
- [`porting/PORTING-NEKO.md`](porting/PORTING-NEKO.md) — detailed porting notes;
  early sections are historical bring-up notes.
- [`porting/NEKO-COMMITS.md`](porting/NEKO-COMMITS.md) — applied commits.
- [`porting/DEVICE-EXTRAS.md`](porting/DEVICE-EXTRAS.md) — optional apps and
  device setup notes.
- [`PUBLISHING.md`](PUBLISHING.md) — suggested GitHub publication checklist.

## Credits and license

This project is based on LineageOS and AOSP. The Neko feature work originates
from the WeiguangTWK `patches_for_build_marble_AOSP` project (GPL-3.0); full
upstream credits are preserved in
[`third_party/neko/README.md`](third_party/neko/README.md). See
[`NOTICE.md`](NOTICE.md) for third-party notices.

Project contributors are listed in [`CONTRIBUTORS.md`](CONTRIBUTORS.md).

The repository is distributed under **GPL-3.0**; see [`LICENSE`](LICENSE).
No vendor blobs, ROM images, signing keys, keyboxes, or Google/third-party APKs
are included.
