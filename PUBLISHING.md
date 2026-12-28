# Publishing checklist

Repository: `ZKW225/pearl-lineageos-23.2-neko` (public)

<https://github.com/ZKW225/pearl-lineageos-23.2-neko>

Short description:

> Unofficial LineageOS 23.2 porting overlay for the Redmi Note 12T Pro
> (pearl), with Neko TEE/hide/memory features and a Quick Settings flashlight
> fix.

## Push updates

The local `origin` remote is configured for SSH:

```bash
git remote -v   # origin  git@github.com:ZKW225/pearl-lineageos-23.2-neko.git
git push
```

Visibility can be changed in the repository's Settings → General → Danger zone.
Do not commit local signing keys, keyboxes, APKs, logs, or build outputs;
`.gitignore` excludes the common cases.

## Published release (v23.2-pearl-neko-20261228)

Published on 2026-12-29:
<https://github.com/ZKW225/pearl-lineageos-23.2-neko/releases/tag/v23.2-pearl-neko-20261228>

The release has three assets (fastboot archive, base Recovery OTA, and
`SHA256SUMS`). GitHub's recorded asset digests match the SHA-256 values in
`release/SHA256SUMS`.

Large binaries are intentionally not in Git. The recommended release is one
combined fastboot line-flash package, which fits under GitHub's 2 GB per-file
limit:

- `pearl-lineageos-23.2-neko-fastboot-20261228.tar.xz`

It contains the verified 20261226 Neko base images plus the 20261228 flashlight
`system_ext.img`, together with `flash_all.sh` / `flash_all.bat`, a README, and
`SHA256SUMS`. Windows users can extract it with 7-Zip; Linux/macOS users can
use `tar -xJf`.

Optional alternative (recovery/card flash, **no flashlight fix**):

- `lineage-23.2-20261226-UNOFFICIAL-pearl.zip`

The release folder intentionally contains only these two assets (plus
`README.md` and `SHA256SUMS`). Loose images (`boot.img`, `vendor_boot.img`,
`dtbo.img`, `vbmeta.img`, `super_empty.img`, `system_ext.img`) are not released
separately; they are inside the fastboot package, and per-image hashes are in
`release/fastboot/SHA256SUMS`.

The `.tar.xz`, the base Recovery OTA, and `SHA256SUMS` are attached to the
`v23.2-pearl-neko-20261228` release. See `release/README.md` for hashes and
flashing notes, and `release/fastboot/` for the package scripts and README.

Release assets are staged locally in
`~/android/pearl-lineageos-23.2-neko-release/`.

Release checklist (completed for this release):

1. Confirm the ROM/vendor-blob redistribution terms you are relying on.
2. Confirm that GPL-3.0 is the license you want for the repository.
3. Review `README.md`, `NOTICE.md`, and `porting/TEST-RECORD.md` for accuracy.
4. Check that no device serial, personal path, keybox, signing key, or
   third-party APK is present.
5. Tag the release (`v23.2-pearl-neko-20261228`) and attach the fastboot
   archive, the base Recovery OTA, and checksums.
