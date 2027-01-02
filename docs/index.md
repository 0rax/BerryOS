---
title: Home
nav_order: 1
permalink: /
redirect_from:
  - /docs/overview/
---

# ![BerryOS](assets/berryos-banner.png)

<div class="download-actions">
  <a class="btn btn-primary fs-5 download-button download-debian" href="https://github.com/0rax/BerryOS/releases?q=prerelease%3Afalse+^debian%2F&amp;expanded=true" aria-label="Download Debian variant">
    <img src="{{ '/assets/logos/debian.svg' | relative_url }}" alt="">
    Debian variant
  </a>
  <a class="btn btn-primary fs-5 download-button download-alpine" href="https://github.com/0rax/BerryOS/releases?q=prerelease%3Afalse+^alpine%2F&amp;expanded=true" aria-label="Download Alpine variant">
    <img src="{{ '/assets/logos/alpine.svg' | relative_url }}" alt="">
    Alpine variant
  </a>
  <a class="btn fs-5 download-button download-github" href="https://github.com/0rax/BerryOS" aria-label="View BerryOS on GitHub">
    <img src="{{ '/assets/logos/github.svg' | relative_url }}" alt="">
    View on GitHub
  </a>
</div>

---

BerryOS is a lightweight Linux distribution for Raspberry Pi, based on Debian/Raspbian or Alpine
Linux. It is designed to make unattended provisioning of a Raspberry Pi as simple as provisioning a
cloud instance, using [cloud-init](https://cloud-init.io/).

It gives you a clean base for self-hosting services, running containers or deploying dedicated
devices.

## Choose your base distribution

### {% include distro.html name="debian" %}

The Debian variant aims to provide the same familiar environment as Raspberry Pi OS Lite with fewer
preinstalled packages. It builds on the same Debian/Raspbian package base and uses Raspberry Pi
kernels and firmware to retain compatibility with existing software and hardware. Cloud-init handles
unattended provisioning from the first boot.

### {% include distro.html name="alpine" %}

Based on Alpine Linux, with its Raspberry Pi kernel and firmware packages. Alpine provides a smaller
base using APK, musl libc and OpenRC, making it a good fit for container hosts, small services and
devices with limited resources. Alpine supports Raspberry Pi hardware, but the wider ecosystem of
hardware-specific software and community resources is largely centered on Raspberry Pi OS and
Debian.

See the [FAQ]({{ '/docs/faq/' | relative_url }}#why-are-there-two-variants-of-berryos) for details.

## Compatible hardware

BerryOS provides images for both 32-bit and 64-bit Raspberry Pi models, including older devices such
as the original Pi and Pi Zero. The following table lists the recommended image architecture for
each device family.

{% include hardware.md %}

For help choosing and installing an image, see
[Getting Started]({{ '/docs/getting-started/' | relative_url }}).

## Features

- Ready-to-flash images for multiple Raspberry Pi models.
- Unattended provisioning of users, SSH keys, networking and packages with cloud-init.
- Minimal installation with Ethernet DHCP enabled by default.
- Root filesystem expansion on first boot to use the available storage.
- Independent stable and nightly releases for Debian and Alpine.

## Get started

The [Getting Started guide]({{ '/docs/getting-started/' | relative_url }}) walks you through
choosing the right image, flashing it and connecting to your Raspberry Pi for the first time.

[Getting Started]({{ '/docs/getting-started/' | relative_url }}){: .btn .btn-primary .fs-5 }

For further customization, see the [configuration guide]({{ '/docs/config/' | relative_url }}) and
[cloud-init examples]({{ '/docs/examples/' | relative_url }}).

See the [FAQ]({{ '/docs/faq/' | relative_url }}) for more information about BerryOS and how it
differs from Raspberry Pi OS.
