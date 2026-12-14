#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

if [[ $# != 1 || ! -f $1 || -L $1 || $1 != *.img.zst ]]; then
  echo 'Supply one regular .img.zst file produced by the Pi image build.' >&2
  exit 2
fi

image=$(realpath -- "$1")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

# Decompression checks the compressed frame and writes only into scratch space.
zstd -q -d -c -- "$image" > "$work/disk.img"
partition_table=$(sfdisk --json -- "$work/disk.img")
layout=$(jq -er '
  .partitiontable
  | select(.label == "dos" and .sectorsize == 512 and (.partitions | length) == 2)
  | .partitions as [$firmware, $root]
  | select(($firmware.type == "b" or $firmware.type == "c") and $root.type == "83")
  | select($firmware.start > 0 and $firmware.size > 0 and $root.size > 0)
  | select($firmware.start + $firmware.size <= $root.start)
  | [$firmware.start, $firmware.size, $root.start, $root.size] | @tsv
' <<< "$partition_table")
read -r firmware_start firmware_size root_start root_size <<< "$layout"
if (( (root_start + root_size) * 512 > $(stat -c %s -- "$work/disk.img") )); then
  echo 'The root partition extends beyond the image file.' >&2
  exit 1
fi

firmware="$work/firmware.img"
dd if="$work/disk.img" of="$firmware" bs=4M \
  skip="$((firmware_start * 512))" count="$((firmware_size * 512))" \
  iflag=skip_bytes,count_bytes conv=sparse status=none
mcopy -i "$firmware" ::config.txt "$work/config.txt"
mcopy -i "$firmware" ::bcm2711-rpi-4-b.dtb "$work/pi4.dtb"
kernel=$(awk -F= '$1 == "kernel" && $2 ~ /u-boot/ { print $2; exit }' "$work/config.txt")
if [[ ! $kernel =~ ^[A-Za-z0-9_.-]*u-boot[A-Za-z0-9_.-]*\.bin$ ]]; then
  echo 'The firmware config has no expected U-Boot image.' >&2
  exit 1
fi
mcopy -i "$firmware" "::$kernel" "$work/u-boot.bin"
test -s "$work/pi4.dtb"
test -s "$work/u-boot.bin"

dd if="$work/disk.img" of="$work/root.img" bs=4M \
  skip="$((root_start * 512))" count="$((root_size * 512))" \
  iflag=skip_bytes,count_bytes conv=sparse status=none
debugfs -R 'cat /boot/extlinux/extlinux.conf' "$work/root.img" > "$work/extlinux.conf"
boot_paths=$(awk '
  $1 == "DEFAULT" { defaults++; selected = $2 }
  $1 == "LABEL" { active = $2 == "nixos-default"; if (active) labels++ }
  active && $1 == "LINUX" { kernel = $2 }
  active && $1 == "INITRD" { initrd = $2 }
  END { if (defaults == 1 && selected == "nixos-default" && labels == 1) print kernel, initrd }
' "$work/extlinux.conf")
read -r kernel_image initrd_image <<< "$boot_paths"
if [[ ! $kernel_image =~ ^\.\./nixos/[A-Za-z0-9._-]+-Image$ || ! $initrd_image =~ ^\.\./nixos/[A-Za-z0-9._-]+-initrd$ ]]; then
  echo 'The default extlinux entry must reference a NixOS kernel and initrd.' >&2
  exit 1
fi
for boot_file in "$kernel_image" "$initrd_image"; do
  metadata=$(debugfs -R "stat /boot/${boot_file#../}" "$work/root.img" 2>/dev/null)
  if ! grep -Eq '^Inode:.*Type: regular' <<< "$metadata"; then
    echo 'A default extlinux boot file is missing from the root partition.' >&2
    exit 1
  fi
done

echo 'Verified compressed image, Pi 4 firmware and the NixOS kernel and initrd boot entries.'
sha256sum -- "$image"
