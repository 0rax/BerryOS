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

case "$architecture" in
    armhf) builder_arch=armhf ;;
    armv7) builder_arch=armv7l ;;
    arm64) builder_arch=aarch64 ;;
    *) error "Unsupported BerryOS architecture: $architecture" ;;
esac

source_options=()
case "$distro" in
    alpine) base_os="Alpine Linux" ;;
    debian)
        base_os=Debian
        if [ "$architecture" = armhf ]; then
            base_os=Raspbian
            builder_arch=armv7l
            source_options=(-o image.variant=raspbian -o source.url=https://archive.raspbian.org/raspbian)
        fi
        ;;
    *) error "Unsupported BerryOS distribution: $distro" ;;
esac

section "Step 1: Build root filesystem"
note "Base OS: $base_os $release"
note "Version: ${OS_VERSION:-$(date -u +%Y.%m.%d)}"
note "Arch:    $builder_arch"

info "Running Distrobuilder"
distrobuilder build-dir "$distro/$distro.yaml" "$rootfs" --with-post-files \
    --cache-dir "$work/cache" --sources-dir "$work/sources" \
    -o "image.architecture=$builder_arch" -o "image.release=$release" \
    "${source_options[@]}"
