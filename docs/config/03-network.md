---
title: Network Configuration
parent: Configuration
nav_order: 3
permalink: /docs/config/network/
---

# Network Configuration
{: .no_toc }

---

## Table of contents
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## Introduction

Network configuration in BerryOS is handled by
[`cloud-init`](https://cloudinit.readthedocs.io/en/latest/topics/network-config.html) using the
`network-config` file on the boot partition. This file is available at
`/boot/firmware/network-config` on Debian and `/boot/network-config` on Alpine.

You edit the same `network-config` file on both variants, using the
[version 2 networking config format](https://docs.cloud-init.io/en/latest/reference/network-config-format-v2.html).
Cloud-init reads this file during provisioning and generates the native configuration for each
distribution automatically.

| Distribution                            | Networking tools                | Generated configuration           |
| --------------------------------------- | ------------------------------- | --------------------------------- |
| {% include distro.html name="debian" %} | Netplan with `systemd-networkd` | `/etc/netplan/50-cloud-init.yaml` |
| {% include distro.html name="alpine" %} | ifupdown-ng                     | `/etc/network/interfaces`         |

{: .note }
> Debian passes version 2 configuration directly to Netplan. Alpine uses cloud-init's ENI renderer
> for `ifupdown-ng`, so Netplan-specific extensions may not work there. Use the standard cloud-init
> version 2 settings for configurations shared by both variants.

## Default configuration

By default, BerryOS is configured to configure the `eth0` interface using DHCP for IPv4 assignation
by using the following configuration:

```yaml
version: 2
ethernets:
  eth0:
    dhcp4: true
```

## Connecting to a Wi-Fi network

To connect to a Wi-Fi network, we will need to update our `network-config` file to include the
necessary directive to enable the `wlan0` interface.

```yaml
version: 2
ethernets:
  eth0:
    dhcp4: true
wifis:
  wlan0:
    dhcp4: true
    optional: true
    access-points:
      "My Access Point":
        password: "AP Password"
```

From there you can specify the access point you want to by replacing `"My Acess Point"` with the
SSID of your Wi-Fi network. Be careful, the SSID must be enclosed in quotation marks. You should
also replace `"AP Password"` with the password of your network.

Password do not need to be set in plain text, they can also be set directly as WPA PSK. The PSK form
of a password can be generated using the
[`wpa_passphrase`](https://linux.die.net/man/8/wpa_passphrase) utility on any system with
`wpa_supplicant` installed. This would look like this:

```yaml
version: 2
ethernets:
  eth0:
    dhcp4: true
wifis:
  wlan0:
    dhcp4: true
    optional: true
    access-points:
      "My Access Point":
        password: 046ea35be8d6bd70480d233602146ff58aded1c2892d3aa67c5f6be635e8163f
```

## Hosting a Wi-Fi access point

The default networking setup supports connecting to an existing Wi-Fi access point. On Debian,
Netplan's `mode: ap` setting requires the NetworkManager renderer, which is not installed by default
in BerryOS. Alpine does not use Netplan either.

To configure a Raspberry Pi as a Wi-Fi access point, you can install and configure `hostapd` using
cloud-init's `packages`, `write_files` and `runcmd` directives. On Debian, switching to
NetworkManager is another option, but requires installing and configuring it separately.

See the
[Netplan Wi-Fi configuration reference](https://netplan.readthedocs.io/en/stable/netplan-yaml/#properties-for-device-type-wifis)
and [issue #25](https://github.com/0rax/BerryOS/issues/25) for more details.

## Using a static IPv4

To use a static IPv4 instead of using DHCP for an interface, we need to disable the `dhcp4`
parameter and add the static network configuration we want using `addresses` to set up the IP /
netmask combo and `routes` to set up the default route. Configure a DNS server using `nameservers`
when DHCP is disabled:

```yaml
version: 2
ethernets:
  eth0:
    dhcp4: false
    addresses:
      - 192.168.1.128/24
    nameservers:
      addresses: [192.168.1.1]
    routes:
      - to: 0.0.0.0/0
        via: 192.168.1.1
```

{: .note }
> Netplan supports `to: default`. The examples here use explicit IPv4 and IPv6 prefixes (`0.0.0.0/0`
> and `::/0`) for portability across renderers.

## Enabling IPv6 support

In order to enable IPv6 support via DHCP for an interface, the `dhcp6` parameter of said interface
should be added and set to true. For example, to enable it for the `eth0` interface, your
configuration should look like:

```yaml
version: 2
ethernets:
  eth0:
    dhcp4: true
    dhcp6: true
```

Manual configuration can also be done by using the `addresses` & `routes` parameters:

```yaml
version: 2
ethernets:
  eth0:
    dhcp4: false
    dhcp6: false
    addresses:
      - 192.168.1.128/24
      - 2001:cafe:face:beef::dead:dead/64
    nameservers:
      addresses: [192.168.1.1]
    routes:
      - to: 0.0.0.0/0
        via: 192.168.1.1
      - to: ::/0
        via: 2001:cafe:face::1
```

## References

- [`cloud-init` Networking Config Version 2](https://cloudinit.readthedocs.io/en/latest/topics/network-config-format-v2.html)
- [`netplan` Reference Manual](https://netplan.io/reference/)
- [`netplan` Configuration Examples](https://netplan.io/examples/)
