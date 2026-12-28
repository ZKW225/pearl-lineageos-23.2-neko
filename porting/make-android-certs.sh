#!/usr/bin/env bash
# Create local development signing keys for the pearl LineageOS build.
# These are the AOSP test keys, NOT production LineageOS release keys.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${ANDROID_SRC:-$(cd "$SCRIPT_DIR/.." && pwd)}"
if [ ! -f "$SRC/build/envsetup.sh" ]; then
    echo "ERROR: set ANDROID_SRC to the LineageOS 23.2 source tree" >&2
    exit 1
fi
CERT_DIR="$SRC/.android-certs"
SEC_URL="$SRC/build/make/target/product/security"

if [ -e "$CERT_DIR" ]; then
    echo "Refusing to overwrite existing $CERT_DIR" >&2
    echo "Remove it manually if you really want to recreate local test keys." >&2
    exit 1
fi

[ -d "$SEC_URL" ] || {
    echo "Missing $SEC_URL" >&2
    exit 1
}

mkdir -p "$CERT_DIR"
cp "$SEC_URL"/*.pk8 "$SEC_URL"/*.x509.pem "$CERT_DIR/"
# The pearl device tree requests .android-certs/releasekey.
cp "$CERT_DIR/testkey.pk8" "$CERT_DIR/releasekey.pk8"
cp "$CERT_DIR/testkey.x509.pem" "$CERT_DIR/releasekey.x509.pem"
echo "Created local dev certificates in $CERT_DIR"
