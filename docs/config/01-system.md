---
title: System Configuration
parent: Configuration
nav_order: 1
permalink: /docs/config/system/
---

# System Configuration
{: .no_toc }

---

## Table of contents
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## Introduction

The main goal of using [`cloud-init`](https://cloud-init.io/) in BerryOS is to be able to easily
configure your system during its first startup. It provides quite a lot of possibilities out of the
box that we will explore here.

Unless stated otherwise, the examples below belong in the `user-data` file on the boot partition.
See [Configuration]({{ '/docs/config/' | relative_url }}) for the file locations on each distribution.

## Configuring hostname

Setting the system hostname can be done quite easily using the `hostname` and `manage_etc_hosts`
parameters. `hostname` will define which hostname to use while `manage_etc_hosts` will make sure
that the `/etc/hosts` files is updated accordingly.

```yaml
#cloud-config
hostname: berry
manage_etc_hosts: true
```

Other options are available in the
[Set Hostname `cloud-init` module](https://cloudinit.readthedocs.io/en/latest/topics/modules.html#set-hostname)
such as setting a fully qualified domain name using the `fqdn` directive if needed.

## Setting the system timezone

The timezone can be setup easily using the `timezone` directive. If set, it must be a valid file
under `/usr/share/zoneinfo`.

```yaml
#cloud-config
timezone: "Europe/London"
```

## Updating the system locale

The [Locale cloud-init module](https://docs.cloud-init.io/en/latest/reference/modules.html#locale)
configures the system locale during provisioning. The available locale support depends on the
distribution's C library.

### {% include distro.html name="debian" %}

Debian includes the `locales` package. Set the desired locale using:

```yaml
#cloud-config
locale: en_US.UTF-8
```

### {% include distro.html name="alpine" %}

Alpine uses musl libc, which has more limited locale support. Cloud-init sets the locale through the
shell environment, with `C.UTF-8` as its default. Additional language support may require Alpine's
`musl-locales` packages.

```yaml
#cloud-config
locale: C.UTF-8
```

## Using custom NTP pools

Network time synchronization is particularly useful on Raspberry Pi models without a battery-backed
real-time clock. You can configure a time synchronization client using the
[NTP cloud-init module](https://docs.cloud-init.io/en/latest/reference/modules.html#ntp).

### {% include distro.html name="debian" %}

BerryOS Debian includes and enables `systemd-timesyncd`. For example, to use UK NTP pools:

```yaml
#cloud-config
ntp:
  enabled: true
  ntp_client: systemd-timesyncd
  pools:
    - 0.uk.pool.ntp.org
    - 1.uk.pool.ntp.org
    - 2.uk.pool.ntp.org
    - 3.uk.pool.ntp.org
```

### {% include distro.html name="alpine" %}

BerryOS Alpine includes and enables Chrony (`chronyd` under OpenRC). You can configure custom NTP
pools using cloud-init:

```yaml
#cloud-config
ntp:
  enabled: true
  ntp_client: chrony
  pools:
    - 0.uk.pool.ntp.org
    - 1.uk.pool.ntp.org
```
