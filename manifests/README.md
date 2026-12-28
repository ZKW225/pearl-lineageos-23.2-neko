# Local repo manifests

These manifests capture the extra projects used for the pearl LineageOS 23.2
bring-up. They are copied from the build tree's `.repo/local_manifests/`.

| File | Purpose |
|---|---|
| `pearl.xml` | Device tree, MT6895 common tree, vendor blobs, kernel, hardware, sepolicy_vndr, MTK IMS, and miuicamera projects |
| `mimalloc.xml` | `external/mimalloc` (WeiguangTWK fork, `23.0-dev-sync-upstream`) |

Example setup:

```bash
export ANDROID_SRC="$HOME/android/lineage-23.2"
export REPO_ROOT="/path/to/pearl-lineageos-23.2-neko"
cd "$ANDROID_SRC"
repo init -u https://github.com/LineageOS/android.git -b lineage-23.2
mkdir -p "$ANDROID_SRC/.repo/local_manifests"
cp "$REPO_ROOT/manifests/pearl.xml" "$REPO_ROOT/manifests/mimalloc.xml" \
   "$ANDROID_SRC/.repo/local_manifests/"
cd "$ANDROID_SRC"
repo sync -c --force-sync --no-clone-bundle --no-tags
```

Notes:

- The `github` remote used by these manifests comes from the standard
  LineageOS default manifest. If your manifest does not define it, add the
  corresponding remote or rewrite the project URLs.
- `miuicamera` has no `lineage-23.2` branch upstream, so `pearl.xml` pins it to
  the Android 16 branch `16.2`.
- The bring-up was done against the source state recorded in
  `porting/TEST-RECORD.md`; upstream branches can move. Device/vendor trees
  are also listed in `NOTICE.md`.
- These projects contain source and/or binary blobs under their own licenses;
  they are not copied into this repository.
