#!/bin/bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"

if [ "$#" -ne 6 ]; then
    error "Usage: $0 <alpine|debian> <architecture> <release> <rootfs-directory> <output-directory> <prefix>"
fi

distro=$1
architecture=$2
release=$3
rootfs=$4
output=$5
prefix=$6
LOG_CONTEXT="$distro/$architecture"
project=$(cd "$(dirname "$0")/../.." && pwd)

case "$distro" in
    alpine) boot_mount=/boot ;;
    debian) boot_mount=/boot/firmware ;;
    *) error "Unsupported distribution: $distro" ;;
esac
boot="$rootfs$boot_mount"
mkdir -p "$boot"

section "Step 2: Prepare and export root filesystem"
info "Installing cloud-init seed files in $boot_mount"
for file in user-data meta-data network-config; do
    install -m 0644 "$project/cloud-init/$file" "$boot/$file"
done

info "Validating cloud-init user-data schema"
chroot "$rootfs" cloud-init schema --config-file "$boot_mount/user-data" --annotate

info "Writing BerryOS build information"
build_date=${BUILD_DATE:-$(date -u +%Y-%m-%d)}
version=${OS_VERSION:-${build_date//-/.}}
if [ "$version" = nightly ]; then
    version="Nightly ($build_date)"
fi
printf 'BerryOS %s/%s %s %s\nGenerated using berryos-builder, https://github.com/0rax/BerryOS, %s, %s\n' \
    "${distro^}" "$architecture" "${release^}" "$version" "${GIT_HASH:-unknown}" "$architecture" > "$rootfs/etc/rpi-issue"
install -m 0644 "$rootfs/etc/rpi-issue" "$boot/issue.txt"

info "Configuring Raspberry Pi boot architecture"
case "$architecture" in
    arm64) arm_64bit=1 ;;
    *) arm_64bit=0 ;;
esac
grep -q '@ARM_64BIT@' "$boot/config.txt" || error "Missing @ARM_64BIT@ placeholder in $boot_mount/config.txt"
sed -i "s/@ARM_64BIT@/$arm_64bit/g" "$boot/config.txt"

info "Validating kernel and cloud-init services"
if [ "$distro" = alpine ]; then
    rm -f "$boot/config.txt.old"
    # Alpine creates a compatibility symlink to the boot directory for diskless
    # boot. FAT32 cannot store it, and following it would duplicate the files.
    if [ -L "$boot/boot" ] && [ "$(readlink "$boot/boot")" = . ]; then
        rm "$boot/boot"
    fi
    test -s "$boot/vmlinuz-rpi" || error "Missing or empty $boot_mount/vmlinuz-rpi"
    test -s "$boot/initramfs-rpi" || error "Missing or empty $boot_mount/initramfs-rpi"
    test -L "$rootfs/etc/runlevels/boot/cloud-init-local" || error "cloud-init-local is not enabled in the boot runlevel"
    test -L "$rootfs/etc/runlevels/default/cloud-final" || error "cloud-final is not enabled in the default runlevel"
else
    if [ "$architecture" = arm64 ]; then
        test -s "$boot/kernel8.img" || error "Missing or empty $boot_mount/kernel8.img"
        test -s "$boot/kernel_2712.img" || error "Missing or empty $boot_mount/kernel_2712.img"
    else
        if [ "$architecture" = armhf ]; then
            test -s "$boot/kernel.img" || error "Missing or empty $boot_mount/kernel.img"
        fi
        test -s "$boot/kernel7.img" || error "Missing or empty $boot_mount/kernel7.img"
    fi
    test -s "$rootfs/usr/lib/systemd/system/cloud-init-local.service" || error "Missing or empty cloud-init-local.service"
    info "Configuring systemd-resolved"
    ln -sfn /run/systemd/resolve/stub-resolv.conf "$rootfs/etc/resolv.conf"
fi

info "Validating cloud-init configuration, boot firmware and filesystem placeholders"
test -s "$rootfs/usr/bin/cloud-init" || error "Missing or empty /usr/bin/cloud-init"
test -s "$rootfs/etc/cloud/cloud.cfg.d/99-berryos.cfg" || error "Missing or empty BerryOS cloud-init configuration"
grep -Eq '@ROOT_(PARTUUID|UUID)@' "$boot/cmdline.txt" || error "Missing root partition placeholder in $boot_mount/cmdline.txt"
grep -Eq '@ROOT_(PARTUUID|UUID)@' "$rootfs/etc/fstab" || error "Missing root partition placeholder in /etc/fstab"
test -s "$boot/start.elf" || error "Missing or empty $boot_mount/start.elf"
test -r "$boot/overlays/pps-gpio.dtbo" || error "Missing PPS GPIO device tree overlay"
info "Root filesystem validated"

info "Generating package manifest"
case "$distro" in
    alpine) chroot "$rootfs" apk --no-network list --from installed --manifest | tr ' ' '\t' | sort > "$output/$prefix-packages.txt" ;;
    debian) dpkg-query --admindir="$rootfs/var/lib/dpkg" -W -f='${binary:Package}\t${Version}\n' | sort > "$output/$prefix-packages.txt" ;;
esac

info "Compressing reusable root filesystem archive"
tar --numeric-owner --acls --xattrs -C "$rootfs" -cf - . \
    | xz -T"${XZ_THREADS:-2}" -6 > "$output/$prefix-rootfs.tar.xz"
