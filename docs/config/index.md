---
title: Configuration
has_children: true
nav_order: 3
permalink: /docs/config/
---

# Configuration

BerryOS uses cloud-init's NoCloud datasource. Edit the configuration files on the `bootfs` partition
before first boot. Both variants use the same file names, but mount the boot partition in different
locations once the system is running.

| File             | {% include distro.html name="debian" %} | {% include distro.html name="alpine" %} |
| ---------------- | --------------------------------------- | --------------------------------------- |
| `user-data`      | `/boot/firmware/user-data`              | `/boot/user-data`                       |
| `meta-data`      | `/boot/firmware/meta-data`              | `/boot/meta-data`                       |
| `network-config` | `/boot/firmware/network-config`         | `/boot/network-config`                  |

The examples in this section apply to both variants unless a distribution is specified.
Distribution-specific package names, network renderers and services are documented where applicable.

{: .note-title }
> **Cloud-Init Version**
>
> Debian and Alpine may ship different cloud-init versions and support different options. Use
> `cloud-init --version` to determine which version of the
> [cloud-init documentation](https://docs.cloud-init.io/) applies to your system.
