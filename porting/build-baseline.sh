#!/usr/bin/env bash
# Build the unpatched LineageOS 23.2 baseline for pearl.
set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/env-23.2.sh"

lunch lineage_pearl-trunk_staging-userdebug
mka bacon
