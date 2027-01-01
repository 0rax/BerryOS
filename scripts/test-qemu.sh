#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/common.sh"

usage() {
    cat <<EOF
Usage: $0 [--arch arm64|armv7|armhf] [--disk-size SIZE] <image.img[.xz]> [user-data]

BerryOS image architecture is detected from its filename. For other images,
--arch defaults to arm64. --disk-size uses qemu-img syntax (for example 512M or 4G);
QEMU requires a power-of-two SD card size. The default is 4G.
EOF
}

architecture=arm64
arch_explicit=0
disk_size=4G
positionals=()
while (($#)); do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        --arch)
            [ "$#" -ge 2 ] || error "--arch requires a value"
            architecture=$2
            arch_explicit=1
            shift 2
            continue
            ;;
        --arch=*)
            architecture=${1#*=}
            arch_explicit=1
            ;;
        --disk-size)
            [ "$#" -ge 2 ] || error "--disk-size requires a value"
            disk_size=$2
            shift 2
            continue
            ;;
        --disk-size=*)
            disk_size=${1#*=}
            ;;
        --)
            shift
            while (($#)); do
                positionals+=("$1")
                shift
            done
            break
            ;;
        -* )
            error "Unknown option: $1"
            ;;
        *)
            positionals+=("$1")
            ;;
    esac
    shift
done

if [ "${#positionals[@]}" -lt 1 ] || [ "${#positionals[@]}" -gt 2 ]; then
    usage >&2
    exit 1
fi

image=${positionals[0]}
user_data=${positionals[1]:-}
name=${image##*/}
[ -f "$image" ] || error "Image not found: $image"
[ -z "$user_data" ] || [ -f "$user_data" ] || error "Seed not found: $user_data"

distro=unknown
is_berryos=0
if [[ "$name" =~ ^berryos-(alpine|debian)-[^-]+-(arm64|armv7|armhf)(-(nightly|[0-9]{8}))?\.img(\.xz)?$ ]]; then
    distro=${BASH_REMATCH[1]}
    is_berryos=1
    if [ "$arch_explicit" -eq 0 ]; then
        architecture=${BASH_REMATCH[2]}
    fi
fi

case "$architecture" in
    aarch64) architecture=arm64 ;;
    arm64|armv7|armhf) ;;
    *) error "Unsupported architecture: $architecture (use arm64, armv7 or armhf)" ;;
esac
export LOG_CONTEXT="qemu/$architecture"

case "$architecture" in
    arm64)
        emulator=qemu-system-aarch64
        machine=raspi3b
        dtb=bcm2710-rpi-3-b.dtb
        serial=ttyAMA1
        kernel=kernel8.img
        initramfs=initramfs8
        ;;
    armv7)
        emulator=qemu-system-arm
        machine=raspi2b
        dtb=bcm2709-rpi-2-b.dtb
        serial=ttyAMA0
        kernel=kernel7.img
        initramfs=initramfs7
        ;;
    armhf)
        emulator=qemu-system-arm
        machine=raspi0
        dtb=bcm2708-rpi-zero.dtb
        serial=ttyAMA0
        kernel=kernel.img
        initramfs=initramfs
        ;;
esac

initramfs_required=0
if [ "$is_berryos" -eq 1 ]; then
    case "$distro/$architecture" in
        alpine/arm64|alpine/armv7|alpine/armhf|debian/arm64|debian/armhf) ;;
        *) error "Unsupported BerryOS architecture: $distro/$architecture" ;;
    esac
    if [ "$distro" = alpine ]; then
        initramfs_required=1
        kernel=vmlinuz-rpi
        initramfs=initramfs-rpi
    fi
fi

if [ -n "$user_data" ] && [ "$is_berryos" -eq 0 ]; then
    error "user-data is only supported for BerryOS images"
fi

section "Detected boot configuration"
note "Image File:   $name"
note "Base Distro:  $distro"
note "Architecture: $architecture"
note "QEMU Machine: $machine"
note "Kernel:       $kernel"
note "Initramfs:    $initramfs"
note "Device Tree:  $dtb"
note "SD Card Size: $disk_size"

for tool in "$emulator" mcopy fdtput qemu-img; do
    command -v "$tool" >/dev/null || error "Missing dependency: $tool"
done

work=$(mktemp -d "${TMPDIR:-/tmp}/berryos-qemu.XXXXXX")
trap 'rm -rf "$work"' EXIT
disk="$work/disk.img"

section "Prepare temporary SD card"

# Let mtools select the FAT boot partition from the disk's partition table.
mtools_config="$work/mtools.conf"
cat > "$mtools_config" <<EOF
drive q:
    file="$disk"
    partition=1
EOF
mcopy_boot() {
    MTOOLSRC="$mtools_config" mcopy "$@"
}

case "$image" in
    *.xz)
        command -v xz >/dev/null || error "Missing dependency: xz"
        xz -dc -- "$image" > "$disk"
        ;;
    *) cp -- "$image" "$disk" ;;
esac
qemu-img resize -f raw "$disk" "$disk_size"

mcopy_boot "q:/$kernel" "$work/kernel" >/dev/null 2>&1 \
    || error "Could not find $kernel in the boot partition"
mcopy_boot "q:/$dtb" "$work/dtb" \
    || error "Could not find $dtb in the boot partition"
mcopy_boot q:/cmdline.txt "$work/cmdline.txt" \
    || error "Could not find cmdline.txt in the boot partition"

initramfs_source=
if mcopy_boot "q:/$initramfs" "$work/initramfs" >/dev/null 2>&1; then
    initramfs_source=$initramfs
elif [ "$initramfs_required" -eq 1 ]; then
    error "Could not find the required initramfs in the boot partition"
fi
if [ -z "$initramfs_source" ]; then
    warn "Initramfs not found: QEMU will boot without one"
fi

case "$machine" in
    raspi3b)
        # QEMU uses the PL011 UART as its terminal instead of Bluetooth.
        fdtput -t s "$work/dtb" /soc/serial@7e201000/bluetooth status disabled
        ;;
    raspi0)
        # The emulated Pi Zero lacks the ASB power-management registers.
        fdtput -t s "$work/dtb" /soc/watchdog@7e100000 status disabled
        ;;
esac

if [ "$is_berryos" -eq 1 ]; then
    # The emulated USB Ethernet adapter is exposed as usb0.
    cat > "$work/network-config" <<'EOF'
version: 2
ethernets:
  usb0:
    dhcp4: true
EOF
    mcopy_boot -o "$work/network-config" q:/network-config

    if [ -n "$user_data" ]; then
        info "Installing test user-data"
        mcopy_boot -o "$user_data" q:/user-data
    else
        note "Pass docs/examples/qemu/user-data as the second argument to enable serial login"
    fi
fi

network=user,id=net0
if [ -n "${SSH_PORT:-}" ]; then
    network+=",hostfwd=tcp:127.0.0.1:$SSH_PORT-:22"
fi

section "Boot $machine"
note "Serial console: $serial"
note "Press Ctrl-A, then x to quit QEMU"

qemu_args=(
    -machine "$machine" -accel tcg -nographic -no-reboot
    -kernel "$work/kernel" -dtb "$work/dtb"
)
if [ -n "$initramfs_source" ]; then
    qemu_args+=(-initrd "$work/initramfs")
fi
qemu_args+=(
    -append "$(cat "$work/cmdline.txt") console=$serial,115200 loglevel=7 ignore_loglevel dwc_otg.fiq_enable=0 dwc_otg.fiq_fsm_enable=0"
    -drive "file=$disk,if=sd,format=raw"
    -netdev "$network" -device usb-net,netdev=net0
)
"$emulator" "${qemu_args[@]}"
