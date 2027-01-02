---
title: Getting Started
nav_order: 2
permalink: /docs/getting-started/
---

# Getting Started
{: .no_toc }

---

## Table of contents
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## 1. Choose a distribution

BerryOS is available in two variants. Both use cloud-init for initial configuration.

| Distribution                            | Choose it if you want                                                                                 |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| {% include distro.html name="debian" %} | The Raspberry Pi community and hardware ecosystem, with APT, systemd and broad package compatibility. |
| {% include distro.html name="alpine" %} | The lightest base for containers and small system services, using APK, musl libc and OpenRC.          |

If you are unsure, start with Debian.

## 2. Choose an architecture

Select the image that matches your Raspberry Pi model. These are the recommended architectures for
each device family.

{% include hardware.md %}

Both distributions provide dedicated ARMv6 (`armhf`), ARMv7 (`armv7`) and 64-bit (`arm64`) images.
The Debian variant uses Raspbian for `armhf` to retain compatibility with ARMv6 devices, and
the official Debian package archives for `armv7` and `arm64`. All three use Raspberry Pi kernels
and firmware. Alpine uses its own package archives for all three architectures.

Choose `arm64` on 64-bit-capable models whenever possible.

## 3. Download and flash the image

Choose a release for your distribution and download the `.img.xz` file matching your architecture.

  <a class="btn btn-primary fs-5 download-button download-debian" href="https://github.com/0rax/BerryOS/releases?q=prerelease%3Afalse+^debian%2F&amp;expanded=true">
  <img src="{{ '/assets/logos/debian.svg' | relative_url }}" alt="">
  Debian variant
</a>
  <a class="btn btn-primary fs-5 download-button download-alpine" href="https://github.com/0rax/BerryOS/releases?q=prerelease%3Afalse+^alpine%2F&amp;expanded=true">
  <img src="{{ '/assets/logos/alpine.svg' | relative_url }}" alt="">
  Alpine variant
</a>

Prefer the latest stable release.
[Nightly builds]({{ '/docs/faq/' | relative_url }}#what-are-nightly-builds) are also available for
testing.

1. Insert your microSD card or other supported boot drive into your computer.
2. Open [Raspberry Pi Imager](https://www.raspberrypi.com/software/) or another disk image writer
   and select the downloaded image as a custom image.
3. Select the destination drive and write the image. Existing data on that drive will be erased.
4. Reinsert the drive into your computer if needed to access the `bootfs` partition.

## 4. Configure cloud-init

Open the `bootfs` partition and edit the following files before booting your Raspberry Pi. You can
use any plain text editor.

| File             | Purpose                                              |
| ---------------- | ---------------------------------------------------- |
| `user-data`      | Users, SSH keys, packages and other system settings. |
| `meta-data`      | Hostname and instance ID.                            |
| `network-config` | Ethernet, Wi-Fi and IP addressing.                   |

### Configure your user

Both variants create a `pi` user on first boot with password login disabled by default. Configure
one of the following authentication methods in `user-data` before booting the image.

#### SSH key authentication

Add your public SSH key to `user-data` to enable access.

```yaml
#cloud-config
users:
  - name: pi
    shell: /bin/sh
    lock_passwd: true
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
      - ssh-ed25519 YOUR_PUBLIC_KEY

disable_root: true
ssh_pwauth: false
```

Replace the example key with the contents of your public key file (for example,
`~/.ssh/id_ed25519.pub`). See the
[SSH keys section]({{ '/docs/config/users/' | relative_url }}#importing-ssh-keys) for more options.

#### Password authentication

To use a password instead, configure the user as follows. Replace the placeholder with your own
password.

```yaml
#cloud-config
users:
  - name: pi
    shell: /bin/sh
    lock_passwd: false
    sudo: ALL=(ALL) NOPASSWD:ALL

chpasswd:
  expire: false
  users:
    - name: pi
      password: "REPLACE_WITH_YOUR_PASSWORD"
      type: text
ssh_pwauth: true
```

See [Setting a password]({{ '/docs/config/users/' | relative_url }}#setting-a-password) for more
details, including how to use a password hash.

### Set your hostname

Edit `meta-data` and choose a unique instance ID and hostname for your device.

```yaml
instance-id: berryos-01
local-hostname: berryos-01
```

### Configure networking

Ethernet uses DHCP by default, so a wired connection normally requires no changes. For Wi-Fi,
static addressing and other options, see
[Network Configuration]({{ '/docs/config/network/' | relative_url }}).

## 5. Boot and connect

Safely eject the drive, insert it into your Raspberry Pi, connect Ethernet if applicable and power
it on. Allow a few minutes for the initial boot and cloud-init provisioning.

Find the device's IP address using your router's DHCP lease list, then connect over SSH:

```sh
ssh pi@192.168.1.100
```

Replace `192.168.1.100` with your Raspberry Pi's IP address. Once connected, check that provisioning
has completed:

```sh
cloud-init status --wait
```

You can now configure additional services using the
[cloud-init examples]({{ '/docs/examples/' | relative_url }}) or your own configuration.
