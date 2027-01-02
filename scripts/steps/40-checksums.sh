#!/bin/bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../common.sh"

if [ "$#" -ne 2 ]; then
    error "Usage: $0 <output-directory> <prefix>"
fi

output=$1
prefix=$2

section "Step 4: Generate checksums"
info "Checksumming artifacts in $output"
(
    cd "$output"
    sha256sum "$prefix-rootfs.tar.xz" "$prefix-packages.txt" "$prefix.img.xz" > "$prefix-checksums.txt"
)
info "Built $prefix successfully"
