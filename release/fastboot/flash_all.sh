#!/usr/bin/env bash
# pearl (Redmi Note 12T Pro) LineageOS 23.2 Neko — fastboot flash script
# Package: 20261226 Neko base + 20261228 Quick Settings flashlight system_ext
#
# Usage:
#   ./flash_all.sh              flash and keep user data
#   ./flash_all.sh --clean      flash, erase userdata/metadata, reboot to recovery
#   ./flash_all.sh --no-reboot  flash without rebooting
#   ./flash_all.sh --force      allow a non-pearl product string
#   ./flash_all.sh --help
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

CLEAN=0
REBOOT=1
FORCE=0

usage() {
  cat <<'EOF'
Usage:
  ./flash_all.sh              flash and keep user data
  ./flash_all.sh --clean      flash, erase userdata/metadata, reboot to recovery
  ./flash_all.sh --no-reboot  flash without rebooting
  ./flash_all.sh --force      allow a non-pearl product string
  ./flash_all.sh --help
EOF
}

for arg in "$@"; do
  case "$arg" in
    --clean) CLEAN=1 ;;
    --no-reboot) REBOOT=0 ;;
    --force) FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    *)
      echo "Unknown option: $arg (try --help)" >&2
      exit 2
      ;;
  esac
done

IMAGES=(
  boot.img vendor_boot.img dtbo.img vbmeta.img
  vbmeta_system.img vbmeta_vendor.img super_empty.img
  system.img system_ext.img product.img vendor.img
  odm.img vendor_dlkm.img odm_dlkm.img
)
for f in "${IMAGES[@]}"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: missing image: $f" >&2
    exit 1
  fi
done

if ! command -v fastboot >/dev/null 2>&1; then
  echo "ERROR: fastboot not found in PATH." >&2
  echo "Install Android SDK platform-tools (>= 34) and retry." >&2
  exit 1
fi

fb_var() {
  fastboot getvar "$1" 2>&1 | tr -d '\r' || true
}
in_userspace() {
  fb_var is-userspace | grep -q 'is-userspace: yes'
}
wait_state() {
  local want=$1 i
  for i in $(seq 1 90); do
    if fastboot devices 2>/dev/null | grep -q .; then
      if [ "$want" = userspace ]; then
        if in_userspace; then return 0; fi
      else
        if ! in_userspace; then return 0; fi
      fi
    fi
    sleep 2
  done
  return 1
}

say() { printf '\n=== %s ===\n' "$*"; }
flash_req() {
  printf '  - flashing %s\n' "$1"
  fastboot flash "$1" "$1.img"
}
flash_opt() {
  local part=$1
  printf '  - flashing %s (optional chain partition)\n' "$part"
  if fastboot flash "$part" "$part.img"; then
    :
  else
    echo "    WARNING: $part was not flashed (partition may not exist on this device). Continuing."
  fi
}

say "Checking fastboot device"
if ! wait_state bootloader; then
  echo "ERROR: no fastboot device found." >&2
  echo "Boot the phone into fastboot/bootloader mode, then run this script again." >&2
  exit 1
fi

if in_userspace; then
  echo "Device is currently in fastbootd; rebooting to bootloader..."
  fastboot reboot bootloader
  if ! wait_state bootloader; then
    echo "ERROR: could not reach bootloader mode." >&2
    exit 1
  fi
fi

product="$(fb_var product | sed -n 's/^product: *//p' | head -n 1 | tr -d ' \r')"
if [ -n "$product" ]; then
  case "$product" in
    *pearl*) echo "Device product: $product" ;;
    *)
      if [ "$FORCE" -eq 1 ]; then
        echo "WARNING: product is '$product', expected pearl; continuing due to --force."
      else
        echo "ERROR: product is '$product', expected pearl." >&2
        echo "This package is only for the Redmi Note 12T Pro (pearl)." >&2
        exit 1
      fi
      ;;
  esac
fi

say "1/3 Flashing bootloader-stage images"
for p in boot vendor_boot dtbo vbmeta; do flash_req "$p"; done
flash_opt vbmeta_system
flash_opt vbmeta_vendor

say "2/3 Rebooting into fastbootd"
fastboot reboot fastboot
if ! wait_state userspace; then
  echo "ERROR: device did not enter fastbootd." >&2
  echo "Check the phone screen, then retry or follow the manual steps in README.md." >&2
  exit 1
fi

say "3/3 Resetting super and flashing logical partitions"
fastboot wipe-super super_empty.img
for p in system system_ext product vendor odm vendor_dlkm odm_dlkm; do
  flash_req "$p"
done

if [ "$CLEAN" -eq 1 ]; then
  say "4/4 Clean install: erasing user data"
  if ! fastboot erase userdata; then
    echo "  WARNING: erase userdata failed; recovery formatting is still required." >&2
  fi
  if ! fastboot erase metadata; then
    echo "  WARNING: erase metadata failed; recovery formatting is still required." >&2
  fi
  echo
  echo "NEXT STEP (required): Lineage recovery will open."
  echo "Choose 'Factory data reset', confirm, then reboot to system."
  if [ "$REBOOT" -eq 1 ]; then
    if ! fastboot reboot recovery; then
      echo "Could not reboot to recovery automatically." >&2
      echo "Enter Lineage recovery manually (Redmi devices: power off, then hold Volume Up + Power)." >&2
    fi
  fi
else
  echo
  echo "User data was NOT erased."
  echo "If you are coming from stock or another ROM, you must wipe data:"
  echo "  reboot to Lineage recovery and choose 'Factory data reset'."
  if [ "$REBOOT" -eq 1 ]; then
    fastboot reboot
  fi
fi

say "Done"
