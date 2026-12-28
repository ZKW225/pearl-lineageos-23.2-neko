#!/usr/bin/env bash
# Apply and commit the Neko feature groups to the LineageOS 23.2 tree.
#
# Usage: ANDROID_SRC=/path/to/lineage-23.2 bash porting/apply-neko.sh tee|hide|memory
# The groups must be run in that order. This script does not run repo sync.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${ANDROID_SRC:-$(cd "$SCRIPT_DIR/.." && pwd)}"
if [ ! -f "$SRC/build/envsetup.sh" ]; then
    echo "ERROR: set ANDROID_SRC to the LineageOS 23.2 source tree" >&2
    exit 1
fi
TEE="$SCRIPT_DIR/patches/tee"
HIDE="$SCRIPT_DIR/patches/hide"
AD="$SCRIPT_DIR/adapted"
MEM="$SCRIPT_DIR/patches/memory"
MIMALLOC_BASELINE_HOLD="${MIMALLOC_BASELINE_HOLD:-$HOME/android/mimalloc-baseline-hold}"
MIMALLOC_BASELINE_BP="${MIMALLOC_BASELINE_BP:-$HOME/android/mimalloc-Android.bp.baseline}"

export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-DSH Build}"
export GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-dsh-build@localhost}"
export GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-DSH Build}"
export GIT_COMMITTER_EMAIL="${GIT_COMMITTER_EMAIL:-dsh-build@localhost}"

check_clean() {
    local repo=$1
    if [ -n "$(git -C "$SRC/$repo" status --porcelain)" ]; then
        echo "ERROR: $repo is not clean" >&2
        git -C "$SRC/$repo" status --short >&2
        exit 1
    fi
}

apply_commit() {
    local repo=$1 patch=$2 msg=$3
    check_clean "$repo"
    echo "=== $repo: $msg"
    git -C "$SRC/$repo" apply --check "$patch"
    git -C "$SRC/$repo" apply "$patch"
    git -C "$SRC/$repo" add -A
    git -C "$SRC/$repo" commit -m "$msg"
}

tee_group() {
    local repos=(bionic device/lineage/sepolicy lineage-sdk \
        packages/apps/LineageParts packages/modules/adb system/security)
    local r
    for r in "${repos[@]}"; do check_clean "$r"; done

    apply_commit bionic "$TEE/bionic/all.patch" \
        "Neko: TEE soft emulation (bionic bootloader prop spoof)"
    apply_commit device/lineage/sepolicy \
        "$AD/tee/device/lineage/sepolicy/all.patch" \
        "Neko: TEE soft emulation (sepolicy)"
    apply_commit lineage-sdk "$TEE/lineage-sdk/all.patch" \
        "Neko: TEE soft emulation (settings)"
    apply_commit packages/apps/LineageParts "$TEE/packages/apps/LineageParts/all.patch" \
        "Neko: TEE soft emulation (UI and keybox settings)"
    apply_commit packages/modules/adb "$TEE/packages/modules/adb/all.patch" \
        "Neko: TEE soft emulation (adb root)"
    apply_commit system/security "$TEE/system/security/all.patch" \
        "Neko: TEE soft emulation (keystore2)"
}

hide_group() {
    local repos=(device/lineage/sepolicy frameworks/base \
        hardware/lineage/interfaces hardware/xiaomi lineage-sdk \
        packages/apps/LineageParts packages/apps/Settings system/sepolicy \
        vendor/lineage)
    local r
    for r in "${repos[@]}"; do check_clean "$r"; done

    apply_commit device/lineage/sepolicy \
        "$HIDE/device/lineage/sepolicy/all.patch" \
        "Neko: hide LineageOS traces (sepolicy)"
    apply_commit frameworks/base "$AD/hide/frameworks/base/all.patch" \
        "Neko: hide LineageOS traces (frameworks/base)"
    apply_commit hardware/lineage/interfaces "$HIDE/hardware/lineage/interfaces/all.patch" \
        "Neko: hide LineageOS traces (lineage interfaces)"
    apply_commit hardware/xiaomi "$HIDE/hardware/xiaomi/all.patch" \
        "Neko: hide LineageOS traces (hardware/xiaomi)"
    apply_commit lineage-sdk "$HIDE/lineage-sdk/all.patch" \
        "Neko: hide LineageOS traces (lineage-sdk)"
    apply_commit packages/apps/LineageParts "$HIDE/packages/apps/LineageParts/all.patch" \
        "Neko: hide LineageOS traces (LineageParts)"
    apply_commit packages/apps/Settings "$HIDE/packages/apps/Settings/all.patch" \
        "Neko: hide LineageOS traces (Settings)"
    apply_commit packages/apps/Settings \
        "$AD/hide/packages/apps/Settings/lineage_hide_strings.patch" \
        "Neko: add hide switch string resources"
    apply_commit system/sepolicy "$HIDE/system/sepolicy/all.patch" \
        "Neko: hide LineageOS traces (system sepolicy tests)"
    apply_commit vendor/lineage "$AD/hide/vendor/lineage/all.patch" \
        "Neko: update hidden Lineage SDK product names"
}

memory_group() {
    local repos=(bionic libcore frameworks/base packages/apps/Settings)
    local r
    for r in "${repos[@]}"; do check_clean "$r"; done

    if [ ! -d "$SRC/external/mimalloc" ]; then
        if [ -d "$MIMALLOC_BASELINE_HOLD" ]; then
            mv "$MIMALLOC_BASELINE_HOLD" "$SRC/external/mimalloc"
        else
            echo "ERROR: mimalloc is neither in the tree nor in the baseline hold" >&2
            exit 1
        fi
    fi
    if [ ! -f "$SRC/external/mimalloc/Android.bp" ]; then
        if [ -f "$MIMALLOC_BASELINE_BP" ]; then
            mv "$MIMALLOC_BASELINE_BP" \
                "$SRC/external/mimalloc/Android.bp"
        elif [ -f "$SRC/external/mimalloc/Android.bp.baseline-disabled" ]; then
            mv "$SRC/external/mimalloc/Android.bp.baseline-disabled" \
                "$SRC/external/mimalloc/Android.bp"
        else
            echo "ERROR: mimalloc Android.bp is missing and no baseline backup exists" >&2
            exit 1
        fi
    fi

    apply_commit bionic \
        "$MEM/bionic/0002-Neko-LineageOS-Use-mimalloc-as-memory-allocator.patch" \
        "Neko LineageOS: Use mimalloc as memory allocator"
    apply_commit bionic \
        "$MEM/bionic/0003-malloc-recognize-mimalloc-1-malloc_info-output.patch" \
        "malloc: recognize mimalloc-1 malloc_info output"
    apply_commit bionic \
        "$MEM/bionic/0004-Neko-LineageOS-support-per-process-Scudo-selection.patch" \
        "Neko LineageOS: support per-process Scudo selection"
    apply_commit bionic \
        "$AD/memory/bionic-static-scudo.patch" \
        "Neko LineageOS: keep static libc on Scudo for boot ramdisk"

    apply_commit libcore \
        "$MEM/libcore/0001-Neko-LineageOS-libcore-support-partial-Zygote-preloa.patch" \
        "Neko LineageOS: libcore support partial Zygote preload"

    apply_commit frameworks/base \
        "$MEM/frameworks/base/0009-Neko-LineageOS-Anti-Detection-Fix-up-Dynamic-Resourc.patch" \
        "Neko LineageOS: Anti-Detection: Fix up Dynamic Resources"

    check_clean frameworks/base
    echo "=== frameworks/base: per-app Scudo compatibility"
    git -C "$SRC/frameworks/base" apply --check \
        --exclude='core/java/android/content/res/AssetManager.java' \
        "$MEM/frameworks/base/0022-Neko-LineageOS-Zygote-add-per-app-Scudo-compatibilit.patch"
    git -C "$SRC/frameworks/base" apply \
        --exclude='core/java/android/content/res/AssetManager.java' \
        "$MEM/frameworks/base/0022-Neko-LineageOS-Zygote-add-per-app-Scudo-compatibilit.patch"
    git -C "$SRC/frameworks/base" apply --check \
        "$AD/memory/frameworks-base-assetmanager.patch"
    git -C "$SRC/frameworks/base" apply \
        "$AD/memory/frameworks-base-assetmanager.patch"
    git -C "$SRC/frameworks/base" add -A
    git -C "$SRC/frameworks/base" commit -m \
        "Neko LineageOS: Zygote: add per-app Scudo compatibility mode"

    apply_commit frameworks/base \
        "$MEM/frameworks/base/0023-Neko-LineageOS-Anti-Detection-Prevent-sudo-switch-le.patch" \
        "Neko LineageOS: Anti-Detection: Prevent sudo switch leak"

    check_clean packages/apps/Settings
    echo "=== packages/apps/Settings: memory safety compatibility mode"
    git -C "$SRC/packages/apps/Settings" apply --check \
        --exclude='res/values/strings.xml' \
            --exclude='res/values-zh-rCN/strings.xml' \
            --exclude='res/values-zh-rTW/strings.xml' \
            "$MEM/packages/apps/Settings/0013-Neko-LineageOS-Settings-add-memory-safety-compatibil.patch"
    git -C "$SRC/packages/apps/Settings" apply \
        --exclude='res/values/strings.xml' \
            --exclude='res/values-zh-rCN/strings.xml' \
            --exclude='res/values-zh-rTW/strings.xml' \
            "$MEM/packages/apps/Settings/0013-Neko-LineageOS-Settings-add-memory-safety-compatibil.patch"
    install -D -m 0644 \
        "$AD/memory/settings-strings/values/memory_safety_compatibility_strings.xml" \
        "$SRC/packages/apps/Settings/res/values/memory_safety_compatibility_strings.xml"
    install -D -m 0644 \
        "$AD/memory/settings-strings/values-zh-rCN/memory_safety_compatibility_strings.xml" \
        "$SRC/packages/apps/Settings/res/values-zh-rCN/memory_safety_compatibility_strings.xml"
    install -D -m 0644 \
        "$AD/memory/settings-strings/values-zh-rTW/memory_safety_compatibility_strings.xml" \
        "$SRC/packages/apps/Settings/res/values-zh-rTW/memory_safety_compatibility_strings.xml"
    git -C "$SRC/packages/apps/Settings" add -A
    git -C "$SRC/packages/apps/Settings" commit -m \
        "Neko LineageOS: Settings: add memory safety compatibility mode"
}

case "${1:-}" in
    tee) tee_group ;;
    hide) hide_group ;;
    memory) memory_group ;;
    *)
        echo "Usage: $0 tee|hide|memory" >&2
        echo "Run in order: tee, then hide, then memory." >&2
        exit 2
        ;;
esac
