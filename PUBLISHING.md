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

Large binaries are intentionally not in Git. Keep the base OTA and images from
the local build output and upload them as GitHub Release assets (one copy of the
OTA, not both duplicate files):

- `lineage-23.2-20261226-UNOFFICIAL-pearl.zip`
- `boot.img`, `vendor_boot.img`, `dtbo.img`, `vbmeta.img`
- `system_ext.img` (2026-12-28 flashlight hotfix)

See `release/README.md` for SHA-256 values and flashing notes. The base
`20261226` OTA does not include the flashlight fix. Either flash the
`system_ext` hotfix separately or build a new full OTA with the fix applied.

Before a public release:

1. Confirm the ROM/vendor-blob redistribution terms you are relying on.
2. Confirm that GPL-3.0 is the license you want for the repository.
3. Review `README.md`, `NOTICE.md`, and `porting/TEST-RECORD.md` for accuracy.
4. Check that no device serial, personal path, keybox, signing key, or
   third-party APK is present.
5. Tag the release (for example `v23.2-pearl-neko-20261226`) and attach the
   assets and checksums.
