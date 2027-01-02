---
title: FAQ
nav_order: 5
permalink: /docs/faq/
---

# Frequently asked questions
{: .no_toc }

---

## Table of contents
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## Why are there two variants of BerryOS?

BerryOS started out of a practical need for small, reusable Raspberry Pi base images that could be
provisioned unattended, at a time when Raspberry Pi OS did not support cloud-init. As the project
evolved, Alpine became another natural base for the kinds of services we run on these devices.

- **{% include distro.html name="debian" %}** provides a familiar Raspberry Pi environment with
  broad package compatibility. By staying close to Raspberry Pi OS, it benefits from the extensive
  ecosystem of community guides, libraries, tools and vendor-provided software. It is particularly
  well suited to projects involving GPIO, HATs, sensors and other Raspberry Pi hardware
  integrations.
- **{% include distro.html name="alpine" %}** provides a smaller base built around musl libc,
  BusyBox, APK and OpenRC. It is a good fit for running containers, hosting small services or
  deploying devices with limited resources.

Alpine also ships Raspberry Pi kernels, firmware and device trees, so GPIO and HAT support is
generally available when the required drivers and overlays are present. However, the community and
vendor ecosystem around Alpine on Raspberry Pi is smaller.

Both variants share the same goal of keeping the base system lightweight and easy to provision. They
use the same cloud-init configuration format, so much of your provisioning configuration can be
reused between them. Package names, networking features and service management can differ according
to the base distribution.

## How does BerryOS Debian differ from Raspberry Pi OS Lite?

BerryOS Debian shares its package base, kernel and firmware with Raspberry Pi OS Lite. Its focus is
on providing a minimal, general-purpose system for unattended deployments, with fewer packages and
services installed by default.

Raspberry Pi OS has also
[included cloud-init since its Debian Trixie release](https://www.raspberrypi.com/news/cloud-init-on-raspberry-pi-os/).
BerryOS continues to offer a smaller base with configuration intended to be consistent across Debian
and Alpine.

The main differences in BerryOS Debian are:

- A minimal set of preinstalled packages, with application-specific software installed as needed
  through cloud-init.
- A dedicated `debian/armv7` image based on Debian's native ARMv7 package archive, allowing ARMv7
  devices such as the original Raspberry Pi 2 to use software built for Debian ARMv7, including
  current Docker CE packages. Raspberry Pi OS 32-bit uses Raspbian's ARMv6-compatible package base.
- Upstream Debian cloud-init and Netplan packages, using systemd-networkd for networking. Raspberry
  Pi OS uses
  [NetworkManager by default](https://github.com/RPi-Distro/rpi-cloud-init-mods/blob/pios/trixie/README.md).
- SSH is enabled by default, so configuring an authorized SSH key is sufficient to connect.
  Raspberry Pi OS requires explicitly enabling the SSH service during provisioning.
- An independent image build and release pipeline, including nightly builds and downloadable root
  filesystem archives.

BerryOS Debian aims to retain compatibility with Raspberry Pi hardware and Debian software while
giving users a clean starting point for their own deployments.

## Why is the default user locked?

In April 2022, Raspberry Pi OS [removed its default `pi` account][raspios-default-user] and shared
`raspberry` password to improve security. BerryOS follows the same principle while retaining `pi`
as a predictable default username across both distributions.

BerryOS is designed to be configured before first boot using cloud-init. Shipping a shared password
would create an avoidable security risk, especially for devices deployed unattended on a network.
Instead, the default account is created with its password locked, and SSH password authentication
is disabled. Users can supply their own SSH public key or explicitly configure a password during
provisioning. This gives each device its own credentials from the start.

See [Importing SSH keys]({{ '/docs/config/users/' | relative_url }}#importing-ssh-keys) or
[Setting a password]({{ '/docs/config/users/' | relative_url }}#setting-a-password) for instructions
on setting up access to your device.

## What are nightly builds?

Nightly builds are automatically rebuilt every day from the current BerryOS source code and the
latest available packages for each base distribution. Each successful build replaces the previous
nightly images. This can make initial setup faster because fewer package updates are needed after
first boot.

Nightly images are published automatically after the build completes. They do not undergo manual
boot testing, hardware validation or benchmarking before publication. A successful build alone does
not guarantee that the image will boot or function correctly on every supported Raspberry Pi model.

They may contain regressions introduced by changes to BerryOS itself or by upstream package, kernel
and firmware updates. Nightly builds are provided without warranty and are primarily intended for
testing and early access to changes. For devices where reliability is important, we recommend using
a stable release.

You can download the latest nightly build for either distribution:

- [{% include distro.html name="debian" %} nightly release](https://github.com/0rax/BerryOS/releases/tag/debian%2Fnightly)
- [{% include distro.html name="alpine" %} nightly release](https://github.com/0rax/BerryOS/releases/tag/alpine%2Fnightly)

For stable images, see the
[latest Debian releases](https://github.com/0rax/BerryOS/releases?q=prerelease%3Afalse+^debian%2F&expanded=true)
or
[latest Alpine releases](https://github.com/0rax/BerryOS/releases?q=prerelease%3Afalse+^alpine%2F&expanded=true).

[raspios-default-user]: https://www.raspberrypi.com/news/raspberry-pi-bullseye-update-april-2022/
