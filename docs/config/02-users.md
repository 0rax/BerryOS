---
title: User Configuration
parent: Configuration
nav_order: 2
permalink: /docs/config/users/
---

# User Configuration
{: .no_toc }

---

## Table of contents
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## Introduction

BerryOS creates a default user on first boot using [cloud-init](https://cloud-init.io/). You can
configure or replace this user in the `user-data` file on the boot partition.

## Default User

The default user created on first boot is the same on the Debian and Alpine variants:

- Username: `pi`
- Password: locked by default

For security reasons, BerryOS ships without a default password and disables SSH password
authentication by default. See the [FAQ]({{ '/docs/faq/' | relative_url }}#why-is-the-default-user-locked)
for the reasoning behind this decision.

To log in, either [add an SSH public key](#importing-ssh-keys) or
[set your own password](#setting-a-password) in `user-data` before first boot.

### Setting a password

To configure our user, update its password and allow password authentication when using SSH to log
in, we will rely on the
[Set passwords `cloud-init` module](https://cloudinit.readthedocs.io/en/latest/topics/modules.html#set-passwords).

This module exposes 3 parameters: `ssh_pwauth`, `password` and `chpasswd` which control SSH password
access, the password itself and the password expiration respectively.

For example, to configure a password for `pi`, replace the placeholder below with your own password.
`lock_passwd: false` enables password login for the user, and `ssh_pwauth` controls whether SSH
accepts passwords.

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

Setting `expire: false` avoids an immediate password change at first login.

To store a password hash instead, generate one using `openssl passwd -6` on your computer and use
`hashed_passwd`:

```yaml
#cloud-config
users:
  - name: pi
    shell: /bin/sh
    lock_passwd: false
    sudo: ALL=(ALL) NOPASSWD:ALL
    hashed_passwd: "REPLACE_WITH_YOUR_PASSWORD_HASH"
ssh_pwauth: true
```

Prefer SSH keys where possible, and enable SSH password authentication only if you need it.

### Importing SSH keys

Another option available to enable SSH access is to import your SSH public keys as `authorized_keys`
for the default user. This can be done quite easily using the
[`ssh_authorized_keys`](https://cloudinit.readthedocs.io/en/latest/topics/modules.html#authorized-keys)
and [`ssh_import_id`](https://cloudinit.readthedocs.io/en/latest/topics/modules.html#ssh-import-id)
directives.

If you are using the distribution's default user, you can configure public keys as follows:

```yaml
#cloud-config
users:
  - default
ssh_authorized_keys:
  - ssh-ed25519 YOUR_PUBLIC_KEY
```

Cloud-init also supports importing public keys from GitHub or Launchpad using `ssh_import_id`. This
requires the `ssh-import-id` helper to be present before the cloud-init configuration stage. The
helper is not preinstalled in the current BerryOS images, so the module will skip importing keys.
Supplying public keys directly is the simplest option. On an image with the helper installed, use:

```yaml
#cloud-config
users:
  - default
ssh_import_id:
  - gh:user
  - lp:user
```

## Creating custom users

Another option available it to create your own users instead of using the default user, all the
options available for the default user can also be used for your custom users and can be used in
combination. User creation is handled using the
[User and Groups module](https://cloudinit.readthedocs.io/en/latest/topics/modules.html#users-and-groups)
under the `users` directive.

To retain the distribution's configured default user, include `default` in the list:

```yaml
#cloud-config
users:
  - default
```

This instructs `cloud-init` to create the and configure the default user as configured by the
system, you can disable this behavior by removing `default` in the list. In that case you will need
to add your own user instead.

As an example, let's create a new user named `0rax` and see what each option allows us to configure:

```yaml
#cloud-config
users:
  - name: 0rax                          # User name
    gecos: "JP Roemer"                  # User description
    sudo: ALL=(ALL) NOPASSWD:ALL        # Allow passwordless sudo
    shell: /bin/sh                      # Available on both variants
    lock_passwd: true
    ssh_authorized_keys:
      - ssh-ed25519 YOUR_PUBLIC_KEY

ssh_pwauth: false
```

Debian includes Bash and uses groups such as `sudo`, `dialout` and `plugdev`. Alpine uses BusyBox
`ash` and a different set of system groups, including `wheel`. Specify only groups available on the
target system, and install Bash separately if needed on Alpine.

You can also use this directive to create `system` users if the application you will be setting up
requires it:

```yaml
#cloud-config
users:
- default
- name: myapplication
  shell: /usr/sbin/nologin
  system: true
  lock_passwd: true
```
