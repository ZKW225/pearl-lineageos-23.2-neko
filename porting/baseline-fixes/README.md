# Baseline build fixes

These patches fix issues seen during the initial LineageOS 23.2 pearl build
before the Neko groups. They are not applied by `apply-neko.sh`; apply them to
the corresponding projects first. Commit subjects from the build are recorded
in `porting/NEKO-COMMITS.md` under "Baseline build fixes".

| Repository | Patch | Commit subject |
|---|---|---|
| `external/google-highway` | `google-highway-vendor_available.patch` | `libhwy: make available to vendor` |
| `external/skia` | `skia-skcms-vendor_available.patch` | `libskia_skcms: make available to vendor` |
| `external/XMP-Toolkit-SDK` | `xmp-vendor_available.patch` | `xmp_toolkit_sdk, zuid_md5: make available to vendor` |
| `device/mediatek/sepolicy_vndr` | `mediatek-sepolicy-typec.patch` | `pearl: drop Android 16 /class/typec genfscon` |
| `device/xiaomi/mt6895-common` | `xiaomi-sepolicy-typec.patch` | `mt6895-common: allow vendor typec sysfs access` |

Apply each patch to its project from the tree root, for example:

```bash
export ANDROID_SRC="$HOME/android/lineage-23.2"
git -C "$ANDROID_SRC/external/google-highway" apply \
    porting/baseline-fixes/google-highway-vendor_available.patch
```

Commit the change in that project (use the subject above) before moving on to
the Neko groups. A clean tree is required by `apply-neko.sh`.
