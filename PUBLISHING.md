# Publishing checklist

Suggested repository name: `pearl-lineageos-23.2-neko`

Suggested short description:

> Unofficial LineageOS 23.2 porting overlay for the Redmi Note 12T Pro
> (pearl), with Neko TEE/hide/memory features and a Quick Settings flashlight
> fix.

## Push the repository

The repository was prepared as a local Git repository. No GitHub remote has
been added and nothing has been pushed. Create an empty repository on GitHub,
then:

```bash
git remote add origin git@github.com:<owner>/<repo>.git
git push -u origin main
```

Use a private repository first if the correctness or licensing status has not
yet been reviewed. Do not commit local signing keys, keyboxes, APKs, logs, or
build outputs; `.gitignore` excludes the common cases.

## Suggested release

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

Upload the `.tar.xz`, the base Recovery OTA, and `SHA256SUMS`, state the archive
SHA-256 in the release notes, and tag the release (for example
`v23.2-pearl-neko-20261228`). See `release/README.md` for hashes and flashing
notes, and `release/fastboot/` for the package scripts and README.

Before a public release:

1. Confirm the ROM/vendor-blob redistribution terms you are relying on.
2. Confirm that GPL-3.0 is the license you want for the repository.
3. Review `README.md`, `NOTICE.md`, and `porting/TEST-RECORD.md` for accuracy.
4. Check that no device serial, personal path, keybox, signing key, or
   third-party APK is present.
5. Tag the release (for example `v23.2-pearl-neko-20261228`) and attach the
   fastboot archive and checksums.
