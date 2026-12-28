#!/usr/bin/env bash
# Read-only patch applicability report for the Neko feature groups.
# Missing target repos are reported, not treated as fatal.
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${ROOT:-${ANDROID_SRC:-$(cd "$SCRIPT_DIR/.." && pwd)}}"
NEKO_MEMORY="${NEKO_MEMORY:-$SCRIPT_DIR/patches/memory}"
OUT="$SCRIPT_DIR/patches"

check_one() {
    local repo="$1" patch="$2" label="$3"
    if [ ! -d "$ROOT/$repo" ]; then
        printf '%-62s MISSING REPO\n' "$label"
        return
    fi
    if git -C "$ROOT/$repo" rev-parse --git-dir >/dev/null 2>&1 &&
       (cd "$ROOT/$repo" && git apply --check "$patch" >/tmp/neko-check.log 2>&1); then
        printf '%-62s OK\n' "$label"
    else
        printf '%-62s CONFLICT\n' "$label"
        head -3 /tmp/neko-check.log 2>/dev/null | sed 's/^/    /'
    fi
}

for feature in tee hide; do
    while IFS= read -r patch; do
        rel="${patch#"$OUT/$feature/"}"
        repo="${rel%/all.patch}"
        check_one "$repo" "$patch" "$feature/$repo"
    done < <(find "$OUT/$feature" -name all.patch -type f 2>/dev/null | sort)
done

# bionic memory patches are sequential: 0002 -> 0003 -> 0004.
if [ -d "$ROOT/bionic" ]; then
    tmp="$(mktemp -d /tmp/neko-bionic.XXXXXX)"
    if git -C "$ROOT/bionic" worktree add --detach "$tmp" HEAD >/dev/null 2>&1; then
        (
            cd "$tmp"
            git apply "$NEKO_MEMORY/bionic/0002-Neko-LineageOS-Use-mimalloc-as-memory-allocator.patch" &&
            git apply "$NEKO_MEMORY/bionic/0003-malloc-recognize-mimalloc-1-malloc_info-output.patch" &&
            git apply --check "$NEKO_MEMORY/bionic/0004-Neko-LineageOS-support-per-process-Scudo-selection.patch"
        ) >/tmp/neko-bionic-check.log 2>&1
        if [ $? -eq 0 ]; then
            echo "memory/bionic sequential 0002-0004                             OK"
        else
            echo "memory/bionic sequential 0002-0004                             CONFLICT"
            head -3 /tmp/neko-bionic-check.log | sed 's/^/    /'
        fi
        git -C "$ROOT/bionic" worktree remove --force "$tmp" >/dev/null 2>&1
    else
        echo "memory/bionic worktree creation failed"
        rm -rf "$tmp"
    fi
else
    echo "memory/bionic                                               MISSING REPO"
fi

# Non-bionic memory patches, one check each.
check_one libcore "$NEKO_MEMORY/libcore/0001-Neko-LineageOS-libcore-support-partial-Zygote-preloa.patch" "memory/libcore"
check_one frameworks/base "$NEKO_MEMORY/frameworks/base/0022-Neko-LineageOS-Zygote-add-per-app-Scudo-compatibilit.patch" "memory/frameworks/base-0022"
check_one frameworks/base "$NEKO_MEMORY/frameworks/base/0023-Neko-LineageOS-Anti-Detection-Prevent-sudo-switch-le.patch" "memory/frameworks/base-0023"
check_one packages/apps/Settings "$NEKO_MEMORY/packages/apps/Settings/0013-Neko-LineageOS-Settings-add-memory-safety-compatibil.patch" "memory/Settings-0013"

if [ -d "$ROOT/external/mimalloc" ]; then
    echo "external/mimalloc present"
else
    echo "external/mimalloc missing (needs targeted repo sync)"
fi
