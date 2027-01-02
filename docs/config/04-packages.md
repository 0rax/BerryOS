---
title: Package Management
parent: Configuration
nav_order: 4
permalink: /docs/config/packages/
---

# Package Management
{: .no_toc }

---

## Table of contents
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## Introduction

During first boot, cloud-init can update repositories, install packages and upgrade the system using
the
[Package module](https://docs.cloud-init.io/en/latest/reference/modules.html#package-update-upgrade-install).
These settings belong in `user-data` and use APT on Debian or APK on Alpine.

## Installing packages

To install packages during provisioning, list them under `packages`. Cloud-init refreshes the
package index as needed before installation. You can also use `package_update: true` to request
an explicit refresh.

For example, if you wanted to install the `vim` and `htop` packages during provisioning, it would
look like this:

```yaml
#cloud-config
package_update: true
packages:
  - vim
  - htop
```

## Updating system packages

It is also possible, and recommended, to upgrade all existing package in the system at first-boot.
This will make sure that your newly configured system is up-to-date with the latest security fixes
available.

Use `package_update` and `package_upgrade` to refresh and upgrade the installed packages. The
`package_reboot_if_required` parameter allows cloud-init to reboot when the distribution signals
that a reboot is required. You can also request a reboot after provisioning with the
[Power State module](https://cloudinit.readthedocs.io/en/latest/topics/modules.html#power-state-change).

```yaml
#cloud-config
package_update: true
package_upgrade: true
package_reboot_if_required: true
```

## Adding extra repositories

### {% include distro.html name="debian" %}

There might be cases where you want to set up extra package repositories to install packages not
available in the official Debian ones. This can be done quite easily using the
[Apt Configure `cloud-init` module](https://cloudinit.readthedocs.io/en/latest/topics/modules.html#apt-configure).

For example, to add the Docker CE repository to your system, you would set it up as follows (replace
`<key_data>` with its real data):

```yaml
#cloud-config
apt:
  preserve_sources_list: true
  sources:
    docker-ce.list:
      source: "deb [arch=arm64] https://download.docker.com/linux/debian trixie stable"
      key: |
        -----BEGIN PGP PUBLIC KEY BLOCK-----
        <key_data>
        -----END PGP PUBLIC KEY BLOCK-----
```

A complete configuration is available in the
[Debian Docker CE example]({{ '/docs/examples/debian/docker/' | relative_url }}).

### {% include distro.html name="alpine" %}

BerryOS Alpine enables the official `main` and `community` repositories by default. To change the
mirror or repository configuration, use the
[APK Configure module](https://docs.cloud-init.io/en/latest/reference/modules.html#apk-configure).

```yaml
#cloud-config
apk_repos:
  alpine_repo:
    base_url: https://dl-cdn.alpinelinux.org/alpine
    version: v3.25
    community_enabled: true
```

Use the version matching your installed Alpine release. See the
[Alpine Docker CE example]({{ '/docs/examples/alpine/docker/' | relative_url }}) for an example using
the default repositories.
