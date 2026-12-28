#!/usr/bin/env bash
# Source this before repo/build commands:
#   export ANDROID_SRC=/path/to/lineage-23.2   # optional if this repo is at $ANDROID_SRC/porting
#   source /path/to/repo/porting/env-23.2.sh
#
# Do not set -u before sourcing: build/envsetup.sh reads unbound variables.

_porting_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${ANDROID_SRC:-}" ]; then
    if [ -f "$_porting_dir/../build/envsetup.sh" ]; then
        ANDROID_SRC="$(cd "$_porting_dir/.." && pwd)"
    else
        echo "ERROR: set ANDROID_SRC to the LineageOS 23.2 source tree" >&2
        return 1 2>/dev/null || exit 1
    fi
fi
export ANDROID_SRC
unset _porting_dir

export PATH="$HOME/bin:$HOME/.local/bin:$PATH"

# Optional: export http_proxy/https_proxy in your shell if your network needs one.
export no_proxy="${no_proxy:-localhost,127.0.0.1}"
export GIT_TERMINAL_PROMPT=0

# Disable MTE leak detection for use-after-free during build (caught by ASan)
export IONICE=""
export NO_BIND_MOUNT=0

# Build caches
export USE_CCACHE=1
export CCACHE_EXEC=/usr/bin/ccache
export CCACHE_DIR="${CCACHE_DIR:-$HOME/android/.ccache}"
export CCACHE_MAXSIZE=25G
export CCACHE_COMPRESS=1

# Git identity for saving patch commits
export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-DSH Build}"
export GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-dsh-build@localhost}"
export GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-DSH Build}"
export GIT_COMMITTER_EMAIL="${GIT_COMMITTER_EMAIL:-dsh-build@localhost}"

if [ ! -f "$ANDROID_SRC/build/envsetup.sh" ]; then
    echo "ERROR: ANDROID_SRC does not look like a LineageOS tree: $ANDROID_SRC" >&2
    return 1 2>/dev/null || exit 1
fi
cd "$ANDROID_SRC"
# shellcheck disable=SC1091
source build/envsetup.sh
