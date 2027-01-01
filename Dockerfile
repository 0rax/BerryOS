# syntax=docker.io/docker/dockerfile:1.28
FROM debian:trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        ca-certificates curl debian-archive-keyring debootstrap distrobuilder \
        dosfstools e2fsprogs genimage gnupg make mtools python3 qemu-user-static \
        rsync xz-utils \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/provision
