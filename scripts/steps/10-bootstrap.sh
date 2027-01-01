#!/bin/bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"

if [ "$#" -ne 4 ]; then
    error "Usage: $0 <alpine|debian> <architecture> <release> <work-directory>"
fi

distro=$1
architecture=$2
release=$3
work=$4
LOG_CONTEXT="$distro/$architecture"
rootfs="$work/rootfs"
project=$(cd "$(dirname "$0")/../.." && pwd)
cd "$project"
mkdir -p "$rootfs"

builder_arch=$architecture
base_os=${distro^}
source_options=()
case "$distro/$architecture" in
    alpine/armv7)
        base_os="Alpine Linux"
        builder_arch=armv7l
        ;;
    alpine/arm64)
        base_os="Alpine Linux"
        builder_arch=aarch64
        ;;
    alpine/armhf)
        base_os="Alpine Linux"
        ;;
    debian/armhf)
        base_os=Raspbian
        builder_arch=armv7l
        source_options=(-o source.url=https://archive.raspbian.org/raspbian)
        ;;
    debian/arm64)
        builder_arch=aarch64
        ;;
    *) error "Unsupported BerryOS build: $distro/$architecture" ;;
esac

section "Step 1: Build root filesystem"
note "Base OS : $base_os $release"
note "Version : ${OS_VERSION:-$(date -u +%Y.%m.%d)}"
note "Arch    : $builder_arch"

info "Running Distrobuilder"
distrobuilder build-dir "$distro/$distro.yaml" "$rootfs" --with-post-files \
    --cache-dir "$work/cache" --sources-dir "$work/sources" \
    -o "image.architecture=$builder_arch" -o "image.release=$release" \
    "${source_options[@]}"
