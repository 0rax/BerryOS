#!/bin/bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"

if [ "$#" -ne 3 ]; then
    error "Usage: $0 <alpine|debian> <rootfs-directory> <output.img[.xz]>"
fi

LOG_CONTEXT=${LOG_CONTEXT:-$1}
case "$1" in
    alpine) boot_mount=/boot ;;
    debian) boot_mount=/boot/firmware ;;
    *) error "Unsupported distribution: $1" ;;
esac
rootfs=$(readlink -f "$2")
output=$(realpath -m "$3")
project=$(cd "$(dirname "$0")/../.." && pwd)

section "Step 3: Pack Raspberry Pi disk image"
work=$(mktemp -d)
fstab="$rootfs/etc/fstab"
cmdline="$rootfs$boot_mount/cmdline.txt"
cp -a "$fstab" "$work/fstab"
cp -a "$cmdline" "$work/cmdline.txt"
cleanup() {
    # Keep the exported tree reusable for downstream image builds.
    cp -a "$work/fstab" "$fstab"
    cp -a "$work/cmdline.txt" "$cmdline"
    rm -rf "$work"
}
trap cleanup EXIT

# Allocate the partition and filesystem identifiers before generating the image.
# Alpine's BusyBox initramfs resolves filesystem UUIDs, while Debian uses PARTUUIDs.
info "Allocating partition and filesystem identifiers"
read -r signature boot_id root_uuid < <(python3 -c 'import secrets, uuid; print(f"{secrets.randbelow(0xffffffff) + 1:08x}", f"{secrets.randbits(32):08X}", uuid.uuid4())')
boot_uuid="${boot_id:0:4}-${boot_id:4:4}"
grep -Eq '@ROOT_(PARTUUID|UUID)@' "$fstab" || error "Missing root partition placeholder in /etc/fstab"
grep -Eq '@BOOT_(PARTUUID|UUID)@' "$fstab" || error "Missing boot partition placeholder in /etc/fstab"
grep -Eq '@ROOT_(PARTUUID|UUID)@' "$cmdline" || error "Missing root partition placeholder in $boot_mount/cmdline.txt"
sed -i -e "s/@ROOT_PARTUUID@/$signature-02/g" -e "s/@BOOT_PARTUUID@/$signature-01/g" \
    -e "s/@ROOT_UUID@/$root_uuid/g" -e "s/@BOOT_UUID@/$boot_uuid/g" "$fstab"
sed -i -e "s/@ROOT_PARTUUID@/$signature-02/g" -e "s/@ROOT_UUID@/$root_uuid/g" "$cmdline"

# Allow spare space for kernel upgrades and first-boot provisioning.
info "Calculating partition sizes"
mib=$((1024 * 1024))
boot_bytes=$(du -sb "$rootfs$boot_mount" | cut -f1)
root_bytes=$(du -sb --exclude="$rootfs$boot_mount" "$rootfs" | cut -f1)
boot_size=$(((boot_bytes + boot_bytes / 4 + 64 * mib + mib - 1) / mib))
root_size=$(((root_bytes + root_bytes / 4 + 128 * mib + mib - 1) / mib))
if [ "$boot_size" -lt 256 ]; then boot_size=256; fi
if [ "$root_size" -lt 512 ]; then root_size=512; fi
note "Boot partition: $boot_size MiB; root partition: $root_size MiB"

sed -e "s|@BOOT_MOUNT@|$boot_mount|g" \
    -e "s/@BOOT_SIZE@/$boot_size/g" \
    -e "s/@ROOT_SIZE@/$root_size/g" \
    -e "s/@DISK_SIGNATURE@/$signature/g" \
    -e "s/@BOOT_ID@/$boot_id/g" \
    -e "s/@ROOT_UUID@/$root_uuid/g" \
    "$project/genimage.cfg" > "$work/genimage.cfg"
mkdir -p "$work/images" "$work/input"
info "Running genimage"
genimage --config "$work/genimage.cfg" --rootpath "$rootfs" \
    --inputpath "$work/input" --outputpath "$work/images" --tmppath "$work/genimage"
if [[ "$output" == *.xz ]]; then
    info "Compressing disk image"
    xz -T"${XZ_THREADS:-2}" -6 -c "$work/images/berryos.img" > "$output"
else
    mv "$work/images/berryos.img" "$output"
fi
info "Wrote disk image to $output"
