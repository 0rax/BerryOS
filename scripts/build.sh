#!/bin/bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
SECONDS=0

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ] || [ -z "${2:-}" ]; then
    error "Usage: $0 <distribution/architecture> <release> [output-directory]"
fi

target=$1
distro=${target%/*}
architecture=${target##*/}
case "$distro" in
    alpine|debian) ;;
    *) error "Unsupported BerryOS distribution: $distro" ;;
esac
case "$architecture" in
    armhf|armv7|arm64) ;;
    *) error "Unsupported BerryOS architecture: $architecture" ;;
esac
release=$2
output=${3:-./dist}
export LOG_CONTEXT="$distro/$architecture"
export BUILD_DATE="${BUILD_DATE:-$(date -u +%Y-%m-%d)}"
export OS_VERSION="${OS_VERSION:-${BUILD_DATE//-/.}}"

if [[ "$OS_VERSION" != nightly && ! "$OS_VERSION" =~ ^[0-9]{4}\.[0-9]{2}\.[0-9]{2}$ ]]; then
    error "Invalid OS_VERSION: $OS_VERSION (expected YYYY.MM.DD or nightly)"
fi

if [ "$(uname -s)" != Linux ] || [ "$(id -u)" -ne 0 ]; then
    error "BerryOS must be built as root on Linux. Use the Makefile to build with Docker."
fi

cd "$(dirname "$(readlink -f "$0")")/.."
project=$PWD
mkdir -p "$output"
output=$(readlink -f "$output")
prefix="berryos-$distro-$release-$architecture-${OS_VERSION//.}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

rootfs="$work/rootfs"
steps="$project/scripts/steps"

"$steps/10-bootstrap.sh" "$distro" "$architecture" "$release" "$work"
"$steps/20-prepare-rootfs.sh" "$distro" "$architecture" "$release" "$rootfs" "$output" "$prefix"
"$steps/30-package-image.sh" "$distro" "$rootfs" "$output/$prefix.img.xz"
"$steps/40-checksums.sh" "$output" "$prefix"

elapsed=$SECONDS
printf -v duration '%dm %ds' "$((elapsed / 60))" "$((elapsed % 60))"
section "Finished: Build took $duration"
