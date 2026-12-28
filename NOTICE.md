# Notices and credits

This is an unofficial, experimental porting repository for the Redmi Note 12T
Pro (`pearl`). It is not affiliated with or endorsed by Xiaomi, Google, or
LineageOS.

## LineageOS and AOSP

The port targets LineageOS 23.2 (Android 16) and includes changes derived from
LineageOS/AOSP code. Those projects remain under their respective licenses.
The full LineageOS/AOSP source tree is not included here.

## Neko patches

The TEE, hide, and memory feature work originates from the
WeiguangTWK `patches_for_build_marble_AOSP` project:

<https://github.com/WeiguangTWK/patches_for_build_marble_AOSP>

The Neko patches are licensed under **GNU GPL v3**. The upstream README with
credits and the verbatim license are preserved in
[`third_party/neko/README.md`](third_party/neko/README.md) and
[`third_party/neko/LICENSE`](third_party/neko/LICENSE). The README credits
Chaitanyakm, ArianK16a, Project CrDroid, HMA-OSS, TEESimulator, Team Paranoid
and VoltageOS, among others.

Selected raw patches needed to reproduce the port are included under
`porting/patches/`.

## Device and vendor projects

The local manifests reference the Xiaomi-MT6896-OSS GitHub projects for the
`pearl` device and MT6895 platform:

<https://github.com/Xiaomi-MT6896-OSS>

Those device/vendor repositories are not copied into this repository. Their
licenses and redistribution terms apply separately.

## Other notes

- The `external/mimalloc` project referenced by `manifests/mimalloc.xml` is a
  separate WeiguangTWK fork.
- Optional app notes in `porting/DEVICE-EXTRAS.md` mention third-party
  software (microG, Google Photos, AGC/GCam, FlClash). Their binaries are not
  included and their own licenses apply.
- No vendor blobs, ROM images, signing keys, keyboxes, or Google Play/GMS
  packages are included in this repository.

## License

This repository is distributed under **GNU GPL v3**. See `LICENSE`.
