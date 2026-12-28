# Test record — pearl / LineageOS 23.2

Date: 2026-12-26 (CST)
Target: Redmi Note 12T Pro (`pearl`, MT6895)
Product: `lineage_pearl`
Build variant: `lineage_pearl-trunk_staging-userdebug`
Lunch command: `lunch lineage_pearl-trunk_staging-userdebug`
Build command: `bash porting/build-baseline.sh` → `mka bacon`
Package: `WITH_GMS := false`

## Environment

- Host: Ubuntu 24.04.5, 16 threads, 31GB RAM, ~560GB disk.
- Source: `$ANDROID_SRC`, synced via repo with local
  manifests and BFSU AOSP/Lineage remotes.
- Neko upstream assets:
  - main 23.2 TEE/hide aggregate patches
  - avium split commits for the memory compatibility feature
- Local signing keys: `.android-certs`, generated from AOSP test keys
  (development use only; not production LineageOS release keys).

## Baseline build

- Build fixes needed for the unpatched tree:
  - `external/google-highway/Android.bp` (`libhwy` vendor_available)
  - `external/skia/Android.bp` (`libskia_skcms` vendor_available)
  - `external/XMP-Toolkit-SDK/Android.bp` (`xmp_toolkit_sdk`, `zuid_md5`
    vendor_available)
  - `.android-certs` created from AOSP test keys.
  - `external/mimalloc` directory must remain in the tree so `repo manifest -r`
    can generate `build-manifest.xml`; its `Android.bp` was moved to
    `~/android/mimalloc-Android.bp.baseline` for the unpatched
    build and was restored before applying the memory patches.
- First full build (`~/android/build-baseline-6.log`) stopped at 73% after
  4h38m with a sepolicy genfscon conflict: the platform labels
  `/sys/class/typec` as `sysfs_typec`, while the MTK vendor policy labeled it
  `sysfs_usb_nonplat`.
  - Fix: removed the MTK `/class/typec` genfscon and added mirror
    `sysfs_typec` allows in
    `device/xiaomi/mt6895-common/sepolicy/vendor/typec_compat.te`.
  - The `precompiled_sepolicy` target then built successfully (`TARGET_RC=0`).
- Second failure (`~/android/build-baseline-7.log`), at 61% of the resumed
  graph: `repo manifest -r` could not find the temporarily removed
  `external/mimalloc` worktree.
  - Fix: restored the directory, moved only `Android.bp` out, verified
    `repo manifest -r` succeeds, and resumed the build.
- Baseline build eventually succeeded: `~/android/build-baseline-8.log`,
  `BUILD_RC=0`, all 21,774 actions in the resumed graph completed.
  - OTA zip:
    `out/target/product/pearl/lineage-23.2-20261226-UNOFFICIAL-pearl.zip`
    (about 1.85GB, signed; metadata `pre-device=pearl`, stock-fingerprint
    `post-build`, sdk 36).
  - Flashable artifacts backed up to `~/android/baseline-23.2/`.
  - Build-fix and Neko commit hashes are listed in
    `porting/NEKO-COMMITS.md`.

## Device test run 1 — baseline (2026-12-26)

- Device: Redmi Note 12T Pro (`pearl`, MT6895);
  bootloader unlocked, verified boot orange.
- Device-tree facts: A/B updater, dynamic partitions, super partition,
  boot/vendor_boot header v4; bootloader and super images are included in the
  update package.
- Baseline OTA installed to slot B and booted:
  - `23.2-20261226-UNOFFICIAL-pearl`, Android 16 / SDK 36,
    build `BP4A.251205.006 dev-keys`.
  - `ro.boot.slot_suffix=_b`; SELinux Enforcing; `sys.boot_completed=1`.
- First boot showed `enablefilecrypto_failed`; fixed by **Factory data reset**
  in recovery.
- A one-time SystemUI crash occurred at first boot
  (`NullPointerException` in `DaggerReference...DisplaySubcomponent`); after a
  normal reboot and 15 s boot no crash occurred and SystemUI was stable.
- Observed hardware/services:
  - SIM1 loaded; baseband
    `MOLY.NR16.R1.MP3.TC8.PR1.SP.V5.P59`.
  - Camera, fingerprint, NFC, Wi-Fi, Bluetooth, telephony features present;
    Wi-Fi enabled, Bluetooth off.
  - AOSP camera package present; `miuicamera`/Dolby package not seen.
  - Home screenshot: `~/android/baseline-23.2/baseline-home.png`.
- Installation issues and fixes:
  - `fastboot erase metadata` left metadata/userdata unformatted and recovery
    could not mount them; fixed in recovery with `mke2fs -t ext4` for metadata
    and `make_f2fs` for f2fs userdata.
  - Stale super metadata produced
    `Invalid logical partition metadata slot number`; fixed in fastbootd with
    `fastboot wipe-super` using the target `super_empty.img`.
  - First-boot file-based encryption failure was fixed by recovery Factory data
    reset.
- Only basic boot/hardware availability was checked; the full matrix below was
  not completed.

## Patched build run 1 — bootloop (2026-12-26)

- Patched OTA was installed to slot A but bootlooped.
- Pstore panic:
  `Kernel panic - not syncing: Attempted to kill init! exitcode=0x00007f00`;
  init exited with 127 at about 0.53 s before normal init logs.
- Logs:
  - `~/android/patched-23.2/bootloop-logs/console-ramoops-0`
  - `~/android/patched-23.2/bootloop-logs/dmesg-ramoops-0`
- Isolation:
  - Baseline system + patched boot also bootlooped, so the patched system was
    not required to trigger the panic.
  - Unpacked baseline and patched boot images have **identical kernels**
    (SHA256 `661ea17c2851791bdfe8033978fe7fa32f18a692adf06ad90ce4b730367204fd`);
    only boot ramdisks differ (2,820,533 vs 2,943,750 bytes).
  - Ramdisk differences are confined to statically linked bionic consumers:
    `init`, `getevent`, `getprop`, `modprobe`, `setprop`, `snapuserd`,
    `snapuserd_ramdisk`, `start`, `stop`, `toolbox_ramdisk`; the only
    `build.prop` change is the build date.
  - The patched `init` is statically linked and contains mimalloc symbols;
    the baseline init does not. The TEE bionic commit removes no init logic and
    its bionic diff matches the avium split patch.
- After repeated recovery attempts both A/B slots were marked unbootable and
  fastboot/recovery key entry stopped working; MediaTek BROM remained
  accessible.

## Rescue and current state (2026-12-27)

- Official firmware was restored (user-reported via Windows rescue tooling);
  verified over ADB:
  - HyperOS `OS3.0.3.0.VLHCNXM` (Android 15), current slot A.
  - `ro.boot.flash.locked=0`, `ro.boot.vbmeta.device_state=unlocked`,
    verified boot orange; fastboot accessible.
- BROM investigation before restore: MT6895 with SBC/SLA/DAA enabled; auth was
  accepted (`NO_AUTH_NEEDED`) but mtkclient failed at `DA_Send`. The Windows
  rescue material remains in `pearl-rescue/` on the F3598... disk.

## Hybrid boot test (2026-12-27)

- Purpose: isolate whether the patched **system** can boot independently of the
  patched static-libc boot ramdisk.
- Flashed via fastboot:
  - baseline `boot.img` and `vendor_boot.img`;
  - patched `vbmeta.img` (top-level flags already 3: verity/verification
    disabled);
  - fastbootd `wipe-super` with target `super_empty.img`, then patched
    `system`, `system_ext`, `product`, `vendor`, `odm`, `vendor_dlkm`,
    `odm_dlkm` images;
  - `vbmeta_system`/`vbmeta_vendor` do not exist on this GPT, so those two
    fastboot-info entries were skipped.
  - `fastboot format` was rejected because the partitions were raw; `userdata`
    and `metadata` were erased, then formatted through Lineage recovery
    Factory data reset (`Data wipe complete`).
- Lineage recovery 23.2 booted from the baseline boot ramdisk, confirming the
  baseline static init path works. Factory data reset completed
  (`Formatting /data... /metadata... Data wipe complete`).
- After reboot the hybrid booted to LineageOS:
  - `sys.boot_completed=1`, ADB `device` (authorized).
  - `ro.lineage.version=23.2-20261226-UNOFFICIAL-pearl`, Android 16 / SDK 36.
  - `ro.bootimage.build.date=Sat Dec 26 08:06:57 CST 2026` (baseline boot
    ramdisk); `/system/lib64/libc.so` still contains mimalloc (patched system).
  - Current focus was `com.android.settings/SubSettings`.
- Conclusion: the patched system is bootable; the earlier bootloop is confined
  to the patched static-libc boot ramdisk.

- Source fix: bionic commit `8b289c505`
  (`Neko LineageOS: keep static libc on Scudo for boot ramdisk`) keeps
  mimalloc limited to shared libc so boot-ramdisk static binaries keep Scudo.
  Incremental `bootimage` build passed (`BUILD_RC=0`, 7:53); the fixed
  `init` is 3,248,488 bytes (baseline 3,248,544, broken 3,339,904), has no
  mimalloc strings, and the kernel is unchanged.
- Flashed only the fixed boot (`boot-staticfix.img`) over the hybrid system;
  the device booted normally (`sys.boot_completed=1`, ADB authorized).
  `/system/lib64/libc.so` still contains mimalloc, confirming static boot
  binaries no longer use it while dynamic system processes do.
- Current device status after this fixed boot:
  - `gsm.sim.state=LOADED,ABSENT`, `gsm.network.type=NR_SA`; status bar shows
    5G and signal. SIM1 is readable; SIM2 is absent. No SIM re-seat needed.
  - Radio logs show IMS `SETUP_DATA_CALL` errors and retries
    (`ERROR_UNSPECIFIED`) while WWAN voice/data registration is IN_SERVICE;
    if VoLTE/mobile-data issues are observed, investigate IMS separately.

## Neko feature smoke tests (2026-12-27)

Environment: patched system + fixed boot; `WITH_GMS=false`; no keybox and no
user apps initially. Temporary user apps from the phone backup were installed
for Settings UI tests and removed afterwards.

### TEE soft emulate

- `org.lineageos.lineageparts.TEE_SOFT_DEBUG_SETTINGS` opens
  `TeeSoftDebugSettings`; the page contains enable, operation mode, keybox
  path, target applications, and show-system-apps controls.
- Toggling the enable switch through the UI set
  `persist.sys.nhoverride=1`; `getprop ro.boot.verifiedbootstate` then returned
  `green` (the real value was `orange`). Toggling it off restored
  `persist.sys.nhoverride=0` and `ro.boot.verifiedbootstate=orange`.
- Keybox XML import, per-app attestation, and Play Integrity were not tested:
  no keybox file was provided and the build has no GMS/Play Store.
- The ported TEE tree documents (`keystore2/src/TEE_SOFT_DEBUG_REWORK.md`) that
  keybox loading and chain replacement are in place, while `GenerateSoftwareChain`
  is still a placeholder that logs and returns. The global bootloader-property
  spoof works without a keybox; attestation-chain simulation needs an imported
  keybox.
- This build includes framework microG signature-spoofing support
  (`services.jar` contains `MICROG_FAKE_SIGNATURE`), but neither microG nor
  GMS/Play Store is installed. microG can cover some GMS dependencies but not
  Play Integrity or a real Play Store install source.
- Known limitation: `adb root` does not work. LineageOS
  `vendor/lineage/config/common.mk` sets
  `PRODUCT_NOT_DEBUGGABLE_IN_USERDEBUG := true`, yielding `ro.debuggable=0`, so
  the TEE `adb_root.rc` service (gated on `ro.debuggable=1`) never starts.
  `adb root` left the shell at uid 2000. This needs an explicit adaptation if
  root debugging is required on this userdebug build.

### Hide Lineage traces

- With a 64-bit native user app installed (Breezy Weather), its App Info page
  showed `阻止检测 LineageOS 应用` and `伪装为Play商店安装`.
- Toggling the visibility switch wrote `org.breezyweather` to
  `Settings.Secure.lineage_visibility_blocked_packages`; toggling the Play
  Install Spoof switch wrote it to
  `Settings.Secure.lineage_play_store_install_spoof_packages`. Both were
  reverted to null.
- The app process logged
  `AssetManager2 final package group: package=org.system.platform
  assigned_runtime_id=0x3f`, showing the hidden/renamed platform resource group
  at runtime.
- No detection app or Play Store was available, so end-to-end
  detection-bypass and Play-install-spoof behavior were not tested.

### Memory safety compatibility mode

- The Breezy Weather App Info page showed `内存安全宽容模式` for a 64-bit
  native user app (a pure-Java app has `primaryCpuAbi=null` and correctly does
  not show it).
- Enabling the switch set an ActivityManager compat override:
  `USE_SCUDO_ALLOCATOR` (`391684437`) `packageOverrides={org.breezyweather=true}`;
  the app launched successfully. The switch was turned off and the app
  uninstalled.
- `/proc/<pid>/environ` was not readable by the shell, so the runtime
  `LIBC_USE_SCUDO=1` environment variable was not directly observed; the
  framework compat override is verified.

## Test matrix status

- [x] Baseline: boot to system, no bootloop, unlocked bootloader message.
- [x] Patched: boot to system in the final static-libc-fixed build.
- [x] Hybrid system boot: baseline boot ramdisk + patched system (passed;
  `sys.boot_completed=1`).
- [x] Final patched boot with static-libc fix (`sys.boot_completed=1`).
- [ ] SIM/IMS/VoLTE/data, Wi-Fi, Bluetooth (partial: SIM1 loaded, NR_SA/5G
  registration; IMS data calls retry with
  `ERROR_UNSPECIFIED`; Wi-Fi/Bluetooth not re-tested on the patched build).
- [x] Camera and audio (user-verified on 2026-12-27; `miuicamera` and Dolby
  not separately confirmed).
- [x] Fingerprint and calls (user-verified on 2026-12-27).
- [x] USB data/fastboot/ADB (used throughout).
- [ ] Proximity sensor (not independently verified); recovery (baseline
  Lineage recovery was used for Factory data reset; final recovery not
  separately re-tested).
- [ ] `malloc_info` and per-app memory compatibility mode behavior (partial:
  per-app Scudo compat override and app launch verified; runtime env and
  `malloc_info` not directly verified).
- [ ] Keybox import, target attestation, Play Integrity, fingerprint payment
  (TEE property spoof verified; keybox/attestation not tested, no GMS).
- [ ] Hide detection apps, per-app visibility switches, Play Store install
  spoof, Lineage props/services/SELinux (partial: switches, Secure settings
  writes, and `org.system.platform` resource attribute observed; no detection
  app or Play Store installed).

## Patched builds

- TEE group: applied and committed.
- Hide group: applied and committed.
- Memory compatibility group: applied and committed (mimalloc `Android.bp`
  restored).
- First patched build (`~/android/build-patched.log`) failed at Kati because
  product config still referenced the pre-hide module names
  `framework_compatibility_matrix.lineage.xml` and `org.lineageos.platform-res`.
  - Fixed `vendor/lineage/config/common.mk` and
    `vendor/lineage/config/lineage_sdk_common.mk`; commits
    `b80495e05bc7ca853713fc4e1fdc83e63bbd12c7` and
    `73437089f4a1bdd51c2cf4eaaf959dd18ce89020`.
  - The second attempt (`build-patched-2.log`) still rejected
    `org.lineageos.platform-res`; Soong emits `LOCAL_MODULE :=
    org.system.platform-res` because of the new `stem`.
- Third attempt (`build-patched-3.log`) passed Soong/Kati and reached 4% but
  failed compiling Settings Kotlin: the hide switch preferences referenced
  `lineage_visibility_block_{title,summary}` and
  `play_store_install_spoof_{title,summary}`, which the main hide aggregate
  did not add.
  - Fix: added the four strings from Neko patch 11 in new
    `res/values/lineage_hide_strings.xml`, `values-zh-rCN` four strings and
    `values-zh-rTW` two play-store strings; commit
    `d0dd574a643cfa1222b0e5545bbfcb2470f9d6dc`.
- Final combined patched build: `~/android/build-patched-4.log`, `BUILD_RC=0`,
  122,272 actions, completed in 04:03:58.
  - Flashable artifacts copied to `~/android/patched-23.2/`.
  - OTA SHA256:
    - baseline: `83a415fe83766efee94fcfe3706588f85d97e6f0e6eb30c41e3b0107f7eb28dc`
    - patched: `d745ba727dfe293f43bb518586f3b1d466621d2d7512fb33c882cc9f11b59006`
  - Static checks passed: `system/framework/org.system.platform-res.apk`
    exists, `product/etc/vintf/compatibility_matrix.system.xml` exists,
    `libmimalloc` is linked (mimalloc strings in libc), and
    `system/bin/keystore2` contains `tee soft debug`/keybox strings.
- Final patched build with the static-libc fix:
  - `~/android/build-patched-final.log`, `BUILD_RC=0`, 9:10.
  - Final artifacts: `~/android/patched-23.2-final/`.
  - Final OTA SHA256:
    `de454fc604810c049541e7461be2cb9d6133c6fc7fc1a91061e0f45aeb938a0e`.
  - Final boot init is 3,248,488 bytes with no mimalloc; final system
    `/system/lib64/libc.so` contains mimalloc; kernel hash equals baseline.
- Final boot/vendor_boot/vbmeta and logical images were flashed and booted:
  `sys.boot_completed=1`, no crash-buffer entries, SIM1 5G.

## Flashlight Quick Settings fix (2026-12-28)

Symptoms:

- Camera flash worked, but the system Quick Settings flashlight tile was
  disabled/unavailable after boot. `dumpsys` showed
  `flashlightInfo=ErrorLoading`; the legacy controller also had
  `mCameraId=null`, `mTorchAvailable=false`.
- After manually restarting SystemUI, the repository loaded camera 0 and the
  tile became enabled, but a main tile click still did not turn the LED on.
  Repository state stayed `Binary(enabled=false)`.

Root cause:

- `FlashlightRepositoryImpl.start()` attempted camera discovery only once
  before the camera provider was ready at boot. On failure it emitted
  `ErrorLoading` and did not retry.
- `FlashlightTileUserActionInteractor` handled a main Click only for
  `Available.Level`. This device reports `defaultLevel=1` / `maxLevel=1`
  (Binary), so the click path never called `setEnabled`.

Fix:

- Commit: `frameworks/base`
  `ba83fb1c0d7e63d4f6d0a82ee2ffc2d5873aa66d`
  ("SystemUI: retry flashlight initialization and fix binary tile click").
- `FlashlightRepositoryImpl`: retry `ErrorLoading` automatically with
  cooldown 2 → 5 → 10 → 15 → 30 seconds.
- `FlashlightTileUserActionInteractor`: main Click toggles for
  `FlashlightModel.Available.Binary`; Level devices still open the strength
  dialog.

Build and flash:

- Target: `lunch lineage_pearl-trunk_staging-userdebug`;
  `m systemextimage -j16`; `BUILD_RC=0`, 33:48.
- `system_ext.img` SHA-256:
  `3f47a727f77d6b5d303ff3501239d61503272b8ea008e371c8efbbeb97b83a57`.
- Installed SystemUI APK SHA-256:
  `a769eed3137e2b34535f6089f34d54d7ae3a4a875232b87102bcf0d1e610fe99`.
- Flashed only `system_ext` in fastbootd; boot, vendor, vbmeta, and userdata
  were not changed. No new full OTA was generated; the existing
  `patched-23.2-final` OTA does not include this fix.
- Artifacts and build log:
  `~/android/patched-23.2-flashlight/`.
- Patch:
  `$ANDROID_SRC/porting/flashlight-systemui-fix.patch`.

Verification:

- After reboot, `FlashlightRepository` auto-loaded without manual SystemUI
  restart: `LoadedSuccessfully(cameraId=0, defaultLevel=1, maxLevel=1)`.
- User verified on 2026-12-28: the Quick Settings flashlight tile turns the
  LED on. After the test the repository state was `Binary(enabled=false)`.

## Fastboot release package (2026-12-28)

- Combined fastboot package assembled from the verified 20261226 base images
  and the 20261228 flashlight `system_ext.img`:
  `pearl-lineageos-23.2-neko-fastboot-20261228.tar.xz`.
- Archive: 1,603,790,428 bytes; SHA-256
  `e12b2b9abe53fdd79232f2a15ee01b9dc6437d03c01f11a90f66e59d0ee4be00`.
- Contents: `boot`, `vendor_boot`, `dtbo`, `vbmeta`, `vbmeta_system`,
  `vbmeta_vendor`, `super_empty`, `system`, `system_ext` (20261228),
  `product`, `vendor`, `odm`, `vendor_dlkm`, `odm_dlkm`; plus `flash_all.sh`,
  `flash_all.bat`, README, and `SHA256SUMS`.
- The archive was extracted and verified with `sha256sum -c SHA256SUMS`; all
  14 images and 2 scripts matched their recorded hashes.
- The flash script follows the build's `fastboot-info.txt` sequence with
  `dtbo` added: bootloader stage `boot`, `vendor_boot`, `dtbo`, `vbmeta`, and
  optional `vbmeta_system`/`vbmeta_vendor`; then `fastboot reboot fastboot`,
  `wipe-super super_empty.img`, and the 7 logical partitions. `--clean` erases
  `userdata`/`metadata` and reboots to recovery for Factory data reset; the
  default keeps userdata.
- The `out` images used here differ byte-wise from the Recovery OTA payload
  (the OTA build regenerates images in `target_files`), but they come from the
  same build and the base images / `system_ext` hotfix were separately flashed
  and verified on the device.
- Staged release folder: `~/android/pearl-lineageos-23.2-neko-release/`.

### Keep-data script test (2026-12-29)

`./flash_all.sh` (no `--clean`) was executed end-to-end on the device against
the built package. Flash log: `porting/fastboot-flash-test-20261229.txt`.

- Result: `FLASH_RC=0`, elapsed 132 s, script ended with "Done".
- Bootloader stage: `boot`, `vendor_boot`, `dtbo`, `vbmeta` flashed to the
  active slot. The device GPT does not expose `vbmeta_system`/`vbmeta_vendor`;
  both optional flashes failed with `remote: 'partition does not exist'`, the
  script printed a warning and continued.
- `fastboot reboot fastboot` reached fastbootd; `wipe-super super_empty.img`
  wrote super metadata (392 KB); `system`, `system_ext`, `product`, `vendor`,
  `odm`, `vendor_dlkm`, `odm_dlkm` all flashed with `Resizing '<part>_a'`
  before each. User data was not erased.
- After reboot: `sys.boot_completed=1`,
  `ro.lineage.version=23.2-20261226-UNOFFICIAL-pearl`, slot `_a`,
  bootloader unlocked (orange); app count (205), `android_id`, and `/sdcard`
  contents were unchanged from before the flash.
- `FlashlightRepository` auto-loaded
  (`LoadedSuccessfully(cameraId=0, defaultLevel=1, maxLevel=1)`); the installed
  `SystemUI.apk` hash still matched
  `a769eed3137e2b34535f6089f34d54d7ae3a4a875232b87102bcf0d1e610fe99`.
  Tapping the QS flashlight tile changed the repository state to
  `Binary(enabled=true)`; tapping again returned `Binary(enabled=false)`. The
  crash log buffer was empty.
- The `--clean` mode (erase userdata/metadata + reboot to recovery for Factory
  data reset) was not run as one shot; its component steps were verified in the
  earlier hybrid boot test.
- Release folder decision: only the fastboot archive and the base Recovery OTA
  are staged for release; loose images are not released separately (they are
  inside the fastboot archive). The staged folder passed `sha256sum -c`.

### `fastboot reboot recovery` test (2026-12-29)

- From fastbootd (`is-userspace: yes`), `fastboot reboot recovery` returned
  `Rebooting into recovery OKAY` (RC 0).
- fastboot devices disappeared; `adb devices` then showed the phone as
  `unauthorized`, i.e. the recovery ADB interface was up but not authorized.
  `adb reboot` failed with `error: device unauthorized`.
- The user confirmed the Lineage recovery UI and chose "Reboot system now".
  After rebooting, `sys.boot_completed=1`,
  `ro.lineage.version=23.2-20261226-UNOFFICIAL-pearl`, app count (205),
  `android_id`, and `/sdcard` were unchanged. No data wipe occurred.
- Implication for `--clean`: the automatic recovery entry works on this device,
  but the Factory data reset and reboot must be done manually in the recovery
  UI; recovery ADB is not pre-authorized.

### GitHub release published (2026-12-29)

- Repository: <https://github.com/ZKW225/pearl-lineageos-23.2-neko> (public).
- Release: `v23.2-pearl-neko-20261228`
  (<https://github.com/ZKW225/pearl-lineageos-23.2-neko/releases/tag/v23.2-pearl-neko-20261228>).
- Assets: `pearl-lineageos-23.2-neko-fastboot-20261228.tar.xz`
  (1,603,790,428 bytes), `lineage-23.2-20261226-UNOFFICIAL-pearl.zip`
  (1,852,312,960 bytes), and `SHA256SUMS`.
- GitHub release asset `digest` values matched the recorded SHA-256 sums in
  `release/SHA256SUMS`; the downloaded `SHA256SUMS` matched the local file
  byte-for-byte.
- Commits are authored by `ZKW225` with `DSH Build` as committer and
  `Co-authored-by`; DSH is also listed in `CONTRIBUTORS.md` (the auto-generated
  GitHub contributor graph only lists GitHub accounts, so it shows `ZKW225`).
