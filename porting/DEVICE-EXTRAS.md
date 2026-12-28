# Optional device extras (not part of the ROM image)

These are post-bring-up notes from the test device. They are not required for
the LineageOS/Neko build and their binaries are not included in this
repository.

## microG

- Installed from official microG GmsCore v0.3.19.252432:
  - microG Services (`com.google.android.gms`) `0.3.19.252432`
  - microG Companion (`com.android.vending`) `0.3.19.52225`
  - microG Services Framework Proxy (`com.google.android.gsf`) `v0.1.0`
- APK signatures matched the microG certificate embedded in the ported
  framework (`MICROG_REAL_SIGNATURE`).
- This framework recognizes microG-signed GmsCore and Companion packages and
  exposes the fake Google signature; microG Self-Check reported all visible
  checks passing (signature spoofing, services, Companion, GsfProxy, and
  permissions).
- No Google account was signed in at the time of testing. Device registration
  and Cloud Messaging therefore remained unregistered/disconnected.
- microG does not implement Play Integrity. Testing Play Integrity would need
  a real GMS/Play Store environment and a Google-trusted keybox.
- `adb root` is not available on this LineageOS userdebug build
  (`PRODUCT_NOT_DEBUGGABLE_IN_USERDEBUG`), which is separate from microG.

## Google Photos and GCam/AGC

- Google Photos 7.64.0 was installed to provide the photo-preview target that
  the community GCam expects. Without it, tapping the AGC thumbnail closed the
  camera instead of opening a viewer; the AGC log showed attempts to start
  `com.google.android.apps.photos` services. With Google Photos installed, the
  thumbnail opens the local photo in `HostPhotoPagerActivity`; direct local
  viewing worked without signing in.
- The GCam that worked was a 2023 AGC 8.4 V9.9R2 build (lur3 library variant,
  package `com.samsung.android.ruler`). The newer BigKaka AGC 8.4.300 V15.1
  crashed on this device with a GL task `createCanvasForImage` error.
- The bundled 8 AGC config files (e.g.
  `⭐极高画质_v9.9.agc`, `⭐⭐6400万像素_v9.9.agc`) caused black preview on this
  Android 16 build. The MTK camera HAL logged an `IonHeap::setExtParam` image
  size mismatch (1280x960 vs 640x480). The AGC data was cleared and left on its
  default configuration.
- The 2023 AGC build's preview is noticeably less smooth than the stock
  camera on this device. No config was loaded when this was observed.
- Related setting paths used during testing: AGC configs were placed in
  `/sdcard/AGC.8.4/configs/`; the working build used the "开启 HDR+" mode.

## FlClash

- FlClash 0.9.7 (arm64, `com.follow.clash`) was installed as a normal user app.
  It is unrelated to the ROM build and is not included here.
