---
title: Install Docker CE
parent: Debian
grand_parent: Examples
nav_order: 1
permalink: /docs/examples/debian/docker/
redirect_from:
  - /docs/examples/docker-ce/
---

# Install Docker CE
{: .no_toc }

---

## Table of contents
{: .no_toc .text-delta }

1. TOC
{:toc}

---

{: .warning }
> Docker Engine v28 was the last major version to support the dedicated 32-bit Raspberry Pi OS
> packages. Official Docker packages do not support ARMv6 devices such as the original Pi and Pi
> Zero. Use `debian/armv7` on ARMv7 devices or `debian/arm64` on 64-bit-capable devices for current
> Docker CE packages. See [Docker's Raspberry Pi OS installation guide][docker-raspios].

## On BerryOS `debian/arm64`

The following configuration installs Docker Engine, Buildx and Compose from Docker's official APT
repository for Debian Trixie. Replace the example password before deploying the image.

```yaml
{% include_relative arm64/user-data %}
```

## On BerryOS `debian/armv7`

The ARMv7 image is built from the official Debian `armhf` package archive. This configuration uses
Docker's Debian ARMv7 packages, suitable for devices such as the original Raspberry Pi 2. Replace
the example password before deploying the image.

```yaml
{% include_relative armv7/user-data %}
```

[docker-raspios]: https://docs.docker.com/engine/install/raspberry-pi-os/
