# Neko features for pearl / LineageOS 23.2 — working notes

> **Historical working notes.** Some early bring-up states below are preserved as
> written. See `TEST-RECORD.md` and the repository README for the final verified
> build and device status.

## Target

- Device: Redmi Note 12T Pro (`pearl`), MediaTek MT6895 / Dimensity 8200-Ultra
- Local tree: `$ANDROID_SRC`
- Product: `lineage_pearl` (from `device/xiaomi/pearl/lineage_pearl.mk`)
- Build variant for bring-up: `lineage_pearl-trunk_staging-userdebug`
  (equivalent: `lunch lineage_pearl trunk_staging userdebug`)
- `WITH_GMS := false`
- Stock/base fingerprint in the product:
  `Redmi/pearl/pearl:15/AP3A.240905.015.A2/OS3.0.3.0.VLHCNXM:user/release-keys`
- Source mirrors: LineageOS/AOSP remotes were rewritten to Tsinghua in
  `.repo/manifests/default.xml`; community repos use the GitHub remote through
  an optional local proxy.

## Early bring-up status (historical)

- Full `repo sync --nmu -c --no-clone-bundle` was still running at the last
  check (about 153 GB). `external/mimalloc` is in `mimalloc.xml` but has not
  been fetched yet; it needs a targeted sync or the next sync after the main
  one finishes.
- Root preparation (`~/android/root-prep-23.2.sh`) completed at
  02:16. `gcc`/`g++`, make, ccache, protoc, adb, fastboot, git-lfs,
  erofs-utils, etc. are installed. `sudo` still requires a password, but the
  build no longer needs root; no NOPASSWD rule is present.
- Host `java` is intentionally absent (LineageOS 18.1+ uses the in-tree JDK).
- ccache is configured for 25 GB at `$HOME/android/.ccache` with compression.
- `porting/env-23.2.sh` sets PATH/proxy/ccache and sources
  `build/envsetup.sh`. `envsetup` works and `lunch
  lineage_pearl-trunk_staging-userdebug` succeeds. `lunch
  lineage_pearl-userdebug` is invalid in this source version (the release
  field is required).
- Prebuilt kernel clang `r416183b` has no `libtinfo`/`ncurses` dependency;
  no Ubuntu 24.04 libtinfo5 workaround is needed.

## Baseline build setup

- Source sync completed after retrying TLS-failed projects with the BFSU
  mirror and reduced concurrency. Both the `aosp` and `lineage` remotes in
  `.repo/manifests/default.xml` currently point at
  `https://mirrors.bfsu.edu.cn/git/...`; `external/mimalloc` was fetched.
- Local baseline build fixes (not Neko patches; saved under
  `porting/baseline-fixes/`):
  - `external/google-highway/Android.bp`: `libhwy` gets
    `vendor_available: true`.
  - `external/skia/Android.bp`: `libskia_skcms` gets
    `vendor_available: true`.
  - `external/XMP-Toolkit-SDK/Android.bp`: `xmp_toolkit_sdk` and
    `zuid_md5` get `vendor_available: true`.
  These are required because `libdng_sdk` is `vendor_available` and depends on
  libjxl, libhwy, libskia_skcms, xmp_toolkit_sdk and zuid_md5.
- The first full build stopped at 73% on a sepolicy genfscon conflict for
  `/sys/class/typec` (`sysfs_typec` on Android 16 vs `sysfs_usb_nonplat` in
  the MTK vendor policy). The MTK rule was removed and matching `sysfs_typec`
  permissions were added in
  `device/xiaomi/mt6895-common/sepolicy/vendor/typec_compat.te`. The saved
  patches are `porting/baseline-fixes/mediatek-sepolicy-typec.patch` and
  `porting/baseline-fixes/xiaomi-sepolicy-typec.patch`. The
  `precompiled_sepolicy` target then built successfully, and the full build
  resumed in `build-baseline-7.log`.
- `.android-certs` was created from AOSP test keys with a matching
  `releasekey` copy. These are local development keys only; the device tree
  sets `PRODUCT_DEFAULT_DEV_CERTIFICATE := .android-certs/releasekey`.
- `external/mimalloc` must remain in the tree so `repo manifest -r` can
  generate `build-manifest.xml`. For the unpatched baseline its `Android.bp`
  is moved to `~/android/mimalloc-Android.bp.baseline`; the
  directory is still present. `porting/apply-neko.sh memory` restores
  `Android.bp` before applying the memory patches.
- `porting/build-baseline.sh` deliberately does not use `set -u`, because
  `build/envsetup.sh` reads variables such as `TOP` during sourcing.
- `porting/make-android-certs.sh` recreates these local test signing keys if
  `.android-certs` needs to be regenerated.
- The unpatched baseline build succeeded: `~/android/build-baseline-8.log`,
  `BUILD_RC=0`; the OTA zip and boot/vendor_boot/dtbo/vbmeta/super_empty
  images are preserved under `~/android/baseline-23.2/`.
- Baseline build fixes and the three Neko commit groups are listed in
  `porting/NEKO-COMMITS.md`. The TEE, hide and memory groups have been applied
  and committed; `external/mimalloc/Android.bp` is restored.
- The hide patch renames the compatibility matrix module to
  `framework_compatibility_matrix.system.xml` and gives the platform resource
  APK the stem `org.system.platform-res`. `vendor/lineage/config/common.mk`
  and `lineage_sdk_common.mk` were updated accordingly (two commits plus an
  adapted patch under `porting/adapted/hide/vendor/lineage/`).
- The hide switch resource strings (`lineage_visibility_block_*` and
  `play_store_install_spoof_*`) were missing from the main hide aggregate and
  were recovered from Neko patch 11; they now live in
  `packages/apps/Settings/res/values*/lineage_hide_strings.xml` (commit
  `d0dd574a643cfa1222b0e5545bbfcb2470f9d6dc`).
- The first combined patched build succeeded (`~/android/build-patched-4.log`,
  `BUILD_RC=0`, 122,272 actions), but its boot ramdisk later bootlooped due to
  mimalloc in static libc. Those images remain in
  `~/android/patched-23.2/` for history.
  - OTA SHA256: `d745ba727dfe293f43bb518586f3b1d466621d2d7512fb33c882cc9f11b59006`.
  - Static checks: `org.system.platform-res.apk`,
    `compatibility_matrix.system.xml`, mimalloc symbols in libc, and TEE
    `tee soft debug` strings in keystore2.
- The final patched build with the static-libc follow-up succeeded
  (`~/android/build-patched-final.log`, `BUILD_RC=0`, 9:10):
  - OTA SHA256:
    `de454fc604810c049541e7461be2cb9d6133c6fc7fc1a91061e0f45aeb938a0e`.
  - Final artifacts are in `~/android/patched-23.2-final/`.
  - Final boot init has no mimalloc; final system `libc.so` still contains
    mimalloc; kernel is identical to baseline.
  - Final boot/vendor_boot/vbmeta and logical images were flashed and the
    device booted: `sys.boot_completed=1`, no crash buffer entries, SIM1
    5G NR_SA.
  - On-device feature tests and known limitations are recorded in
    `porting/TEST-RECORD.md`.
- The baseline OTA SHA256 is
  `83a415fe83766efee94fcfe3706588f85d97e6f0e6eb30c41e3b0107f7eb28dc`.

## Adaptation notes (historical; final patches are included)

- TEE sepolicy conflict resolved in
  `porting/adapted/tee/device/lineage/sepolicy/all.patch`: it updates the
  existing `ro.lineage.device` line with `exact string` and adds the missing
  `sys.lineage_settings_system_version`; `persist.sys.nhoverride` was already
  applied.
- Hide frameworks/base conflict resolved in
  `porting/adapted/hide/frameworks/base/all.patch` (ComputerEngine context
  `public isDebuggable()`).
- TEE+hide combined apply passes on device/lineage/sepolicy, lineage-sdk and
  LineageParts.
- Memory frameworks/base sequence now passes in a fresh worktree:
  `hide(adapted) → 0009 → 0022 --exclude=AssetManager.java →
  adapted/memory/frameworks-base-assetmanager.patch → 0023`.
- Memory Settings: apply hide, then 0013 with the three `strings.xml` hunks
  excluded, then copy the resource files under
  `porting/adapted/memory/settings-strings/`.
- bionic 0002→0003→0004 and libcore 0001 apply.
- Final state: `external/mimalloc` was synced and the full patched build
  completed; see `TEST-RECORD.md`. A new tree still needs those prebuilt
  projects fetched before building.
- The per-feature sections below describe the original Neko bases; the
  adapted state above is authoritative.

## Patch sources and authoritative repo mapping

Build images/patches:

- TEE: main 23.2 `neko-patches/split_patches/01_tee_soft_emulate.patch`
  (30 sections).
- Hide: main 23.2
  `neko-patches/split_patches/04_lineage_visibility_and_vendor_system_migration.patch`
  (47 sections).
- Memory: `neko-patches-avium/split_commits/`, selected patches listed below.

The aggregate Neko files are `repo diff` output with repeated
`project <path>/` markers. `porting/split_neko_patch.py` parses those markers
and assigns every diff to the exact repository. This is authoritative; do not
infer repositories from file paths. Current outputs:

For reproducibility, this repository vendors the selected raw Neko patches that
the scripts apply (`porting/patches/`). Neko upstream credits and the GPLv3
license are preserved in `third_party/neko/`.

- TEE (30 sections): bionic 2, device/lineage/sepolicy 7, lineage-sdk 1,
  packages/apps/LineageParts 8, packages/modules/adb 1, system/security 11.
- Hide (47 sections): device/lineage/sepolicy 11, frameworks/base 11,
  hardware/lineage/interfaces 10, hardware/xiaomi 4, lineage-sdk 5,
  packages/apps/LineageParts 1, packages/apps/Settings 4, system/sepolicy 1.

Notable mappings that earlier heuristic splits got wrong:

- `aidl/touch/...` belongs to `hardware/xiaomi`, not
  `hardware/lineage/interfaces`.
- `res/values/cm_strings.xml` belongs to `packages/apps/Settings`, not
  LineageParts.
- `keystore2/...` paths are relative to the `system/security` repo.
- `common/...` and `qcom/vendor/...` sepolicy files belong to
  `device/lineage/sepolicy`; only `tests/sepolicy_tests.py` belongs to
  `system/sepolicy`.

## Feature groups

### 1. TEE soft emulation (main 23.2 branch)

- Main 23.2 aggregate: 30 files across 6 repos (list above).
- Includes keybox loading and Bootloader prop spoofing; the main 23.2
  implementation does not require the avium branch's RKP/Keymaster patch
  stack.
- Split output: `porting/patches/tee/<repo>/all.patch`.
- Repos passing currently: bionic, lineage-sdk, LineageParts, adb,
  system/security.
- Remaining conflict: `device/lineage/sepolicy/common/private/property_contexts`.
  Current file already has `ro.lineage.device`; the patch wants to add it
  again. Missing lines are `sys.lineage_settings_system_version` and
  `persist.sys.nhoverride`. Adapt the hunk to add only those.
- LineageOS 23.2 integration limitation: `vendor/lineage/config/common.mk`
  sets `PRODUCT_NOT_DEBUGGABLE_IN_USERDEBUG := true`, so `ro.debuggable=0`.
  The TEE patch's `adb_root.rc` service only starts when `ro.debuggable=1`,
  so `adb root` is unavailable on this userdebug build; TEE property spoofing
  and settings UI otherwise work. This needs an explicit gating adaptation if
  adb root is required.

### 2. Hide LineageOS traces (main 23.2 branch)

- 47 files across 8 repos (list above).
- This is more than build.prop spoofing: scheduler/activity changes,
  AssetManager/idmap changes, Lineage service hiding, per-app visibility and
  Play Store install spoof switches.
- Split output: `porting/patches/hide/<repo>/all.patch`.
- Repos passing currently: device/lineage/sepolicy,
  hardware/lineage/interfaces, hardware/xiaomi, lineage-sdk, LineageParts,
  Settings, system/sepolicy.
- Remaining conflict: `frameworks/base/services/core/java/com/android/server/pm/ComputerEngine.java`.
  The patch context has `private static native boolean isDebuggable()` while
  current source has `public static native boolean isDebuggable()`; the actual
  removal of the debug-only guard remains valid. Adapt the context line.
- Do not skip the touch or cm_strings sections; they were mis-mapped earlier
  and apply to hardware/xiaomi and Settings respectively.

### 3. Memory safety compatibility mode (avium branch)

Required patches (not the main 23.2 `12_mimalloc_strategy.patch` alone):

- `bionic/0002` — use mimalloc as memory allocator
- `bionic/0003` — recognize mimalloc-1 `malloc_info` output
- `bionic/0004` — per-process Scudo dispatch selection (`LIBC_USE_SCUDO=1`)
- `libcore/0001` — partial Zygote preload support
- `frameworks/base/0009` — anti-detection dynamic-resource prerequisite that
  introduces `IsLineageSdkPackage` in `AssetManager2.cpp`
- `frameworks/base/0022` — Zygote per-app Scudo compatibility mode
  (re-exec selected app processes, restore runtime state; adds
  `PROPERTY_LINEAGE_SYSTEM` and `ExecInit`)
- `frameworks/base/0023` — unset `SYSTEMSERVERCLASSPATH` in exec-spawned app
  environments (depends on 0022's `ExecInit`)
- `frameworks/base/0031` — later anti-detection resource refactor of 0022;
  optional until the base memory feature is working
- `packages/apps/Settings/0013` — "内存安全宽容模式" per-app switch
- `external/mimalloc` — WeiguangTWK fork, branch `23.0-dev-sync-upstream`

Dependencies/current conflicts:

- bionic 0002 → 0003 → 0004 pass sequential apply in a temporary worktree.
- 0009 is required before 0022; 0022's `AssetManager2.cpp` hunk modifies the
  `IsLineageSdkPackage` function introduced by 0009.
- 0022 also builds on the hide patch's `AssetManager.java` rename to
  `getLineageApkPath()`, so hide must be applied before memory for that file.
- 0022 currently conflicts at `AssetManager.java` and `AssetManager2.cpp`;
  part/all of this is expected until hide and 0009 are in the base.
- 0023 depends on 0022 and `ExecInit.java`; test after 0022 is in.
- Settings 0013 depends on hide: hide adds its strings to
  `res/values/cm_strings.xml`, while memory expects them in `strings.xml`.
  Consolidate the new strings into a consistent resource file; the
  `AppInfoSettings.kt` hunk may apply after hide.
- Current Settings 0013 standalone failures are therefore partly ordering
  artifacts, not necessarily real semantic conflicts.

### Boot ramdisk follow-up (static libc)

- bionic `8b289c505bea1b3123e86dcf61a297d6d4a1d27d` keeps mimalloc in the
  shared libc only and leaves static libc on Scudo.
- Without it, the boot ramdisk's statically linked `init` contains mimalloc
  and the device bootloops with init exit code 127. The fix is applied by
  `porting/apply-neko.sh memory` right after the three bionic memory commits;
  the adapted patch is `porting/adapted/memory/bionic-static-scudo.patch`.

## Suggested application order

1. Build and verify the unpatched 23.2 baseline.
2. Apply hide group per repo (fix ComputerEngine context first).
3. Apply memory prerequisite 0009, then memory 0022/0023 and the other memory
   patches; include 0031 only after the base feature works.
4. Reconcile known overlap:
   - `frameworks/base/core/java/android/content/res/AssetManager.java` is
     touched by hide (path rename) and memory 0022 (resource state).
   - `frameworks/base/services/core/java/com/android/server/pm/ComputerEngine.java`
     is hide-only but needs context adaptation.
   - `packages/apps/Settings/.../AppInfoSettings.kt` is touched by both hide
     and memory; keep both switches.
   - Memory strings must be placed where Settings' resource context expects
     them after hide.
5. Verify each group separately, then the combined build.

`porting/apply-neko.sh tee|hide|memory` implements this application order
with clean-tree checks and commits. It has been syntax-checked; it is not
run until the unpatched baseline build and baseline-fix commits are complete.
The bionic order `TEE patch → 0002 → 0003 → 0004` has been re-verified in a
throwaway worktree with no rejects.

## Known device risks

- **MTK MITEE**: the device tree uses vendor
  `android.hardware.security.keymint@1.0-service.mitee`,
  `gatekeeper.mitee`, `libmt_mitee@1.3`, and TEE firmware/kernel modules.
  Neko's TEE patch modifies AOSP keystore2, not the vendor MITEE stack.
  Boot/key attestation behavior must be validated on device.
- **miuicamera**: `proprietary_vendor_xiaomi_miuicamera-pearl` has no
  `lineage-23.2` branch; the local manifest uses its Android 16 branch `16.2`.
  Camera must be checked in the baseline.
- **Disk**: source + out can approach 400 GB; watch free space and ccache.
- **Runtime state**: memory mode re-execs app processes; without the
  AssetManager/ExecInit prerequisites, apps may boot-loop or lose resources.

## Test matrix

- Baseline: boot, SIM/IMS/VoLTE/data, Wi-Fi, Bluetooth, camera, audio, Dolby,
  fingerprint, proximity sensor, calls, USB, recovery.
- Hide group: detection apps, Lineage app visibility switches, Play Store
  install spoof, Lineage-related props/services/SELinux.
- Memory group: per-app switch in app info, apps such as 12306/云闪付,
  Zygote re-exec stability, reboot, `malloc_info`.
- TEE group: keybox import, target-app attestation, Play Integrity, fingerprint
  payment, keystore2 logs, bootloop-free operation. TEE must be tested last.
- Keep each group's test result separately before combining.

## Build command (after baseline and deps are ready)

```bash
cd $ANDROID_SRC
source build/envsetup.sh
lunch lineage_pearl-trunk_staging-userdebug
mka bacon
```

Use the proxy env and user-local PATH for any `repo`/Git operation that touches
GitHub. Do not run `repo sync` without `--nmu` while the locally edited
manifest remotes are in use.
