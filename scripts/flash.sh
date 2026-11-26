#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

EDL=${EDL:-edl}

partition() {
  case "$1" in
    uboot)  echo boot ;;
    hyp)    echo hyp ;;
    rootfs) echo rootfs ;;
    aboot)  echo aboot ;;
    *)      echo "" ;;
  esac
}

resolve() {
  case "$1" in
    uboot)  nix build .#uboot --no-link --print-out-paths ;;
    rootfs) nix build .#rootfs --no-link --print-out-paths ;;
    aboot)  echo "$(nix build .#lk1st --no-link --print-out-paths)/aboot.mbn" ;;
    hyp)    echo "$(nix build .#hyp --no-link --print-out-paths)/hyp.mbn" ;;
    *)      echo "" ;;
  esac
}

usage() {
  cat <<EOF
Write build artifacts to the device. The device must be in 9008 (EDL).

  uboot   -> boot     ext2: u-boot with dtb
  rootfs  -> rootfs   ext4: NixOS rootfs with kernel/initrd
  aboot   -> aboot    lk1st
  hyp     -> hyp      qhypstub

Kernel updates do not need a reflash:
  nixos-rebuild switch --flake .#ufi003 --target-host root@192.168.68.1

Usage:
  ./scripts/flash.sh aboot hyp
  ./scripts/flash.sh uboot rootfs
  ./scripts/flash.sh reset
EOF
}

if [ $# -eq 0 ]; then
  usage
  exit 1
fi

for target in "$@"; do
  if [ "$target" = "reset" ]; then
    echo "==> resetting device"
    $EDL reset --resetmode=reset
    continue
  fi

  part=$(partition "$target")
  src=$(resolve "$target")
  if [ -z "$part" ] || [ -z "$src" ]; then
    echo "unknown target: $target (expected uboot / rootfs / aboot / hyp / reset)" >&2
    exit 1
  fi
  if [ ! -f "$src" ]; then
    echo "artifact not found: $src" >&2
    exit 1
  fi

  echo "==> writing $part ($(stat -c %s "$src") B) <- $src"
  $EDL w "$part" "$src" --memory=eMMC
done
