# ![BerryOS](docs/assets/berryos-banner.png)

BerryOS is a lightweight Linux distribution for Raspberry Pi, based on Debian/Raspbian or Alpine
Linux. It is designed to make unattended provisioning of a Raspberry Pi as simple as provisioning a
cloud instance, using [cloud-init](https://cloud-init.io/).

BerryOS provides minimal, flashable images. Each image boots from a regular disk installation and
uses cloud-init NoCloud to provision a user, hostname, networking and SSH access on first boot. It
gives you a clean base for self-hosting services, running containers or deploying dedicated devices.

For installation and first-boot configuration, see the
[BerryOS documentation](https://berryos.wiki/). This README covers image building and development
with the Distrobuilder-based pipeline.

## Build targets

| Distribution | Release | Architectures             |
| ------------ | ------- | ------------------------- |
| Debian       | Trixie  | `armhf`, `armv7`, `arm64` |
| Alpine       | 3.25    | `armhf`, `armv7`, `arm64` |

See [compatible hardware](https://berryos.wiki/#compatible-hardware) for recommended images by
Raspberry Pi model.

The Debian `armhf` build uses the Raspbian archive, which targets ARMv6 with hardware floating
point, and the Raspberry Pi `v6` and `v7` kernels. The `armv7` build uses the official Debian
`armhf` archive and the Raspberry Pi `v7` kernel. The ARM64 build uses the Debian archive and the
Raspberry Pi `v8` and `2712` kernels. All three use the Raspberry Pi firmware repository. Alpine
uses its official `linux-rpi` kernel and bootloader packages for each architecture.

## Building

The Makefile builds images using the included Docker Compose builder service. The builder requires
filesystem and chroot privileges and operates on temporary build directories. It does not write to
physical disks.

```sh
make all      # All six images (default)
make alpine   # All Alpine architectures
make debian   # All Debian architectures

make alpine/armhf
make alpine/armv7
make alpine/arm64
make debian/armhf
make debian/armv7
make debian/arm64
```

The Docker host must support executing the target architecture's binaries, either natively or via a
compatible QEMU user-mode `binfmt_misc` handler. Apple Silicon needs ARM32 emulation for the 32-bit
builds.

When using Docker, initialize the builder with:

```sh
make setup-builder
```

This detects the Docker host's architecture, registers the required emulators with
[tonistiigi/binfmt](https://github.com/tonistiigi/binfmt) (`arm` on ARM64, `arm,arm64` on AMD64),
and builds or refreshes the local builder image.

The Docker builder contains the build tools only. It mounts the current checkout read-only at
`/opt/provision` and the output directory read-write at `/opt/provision/dist`, so changes to the
image definitions and rootfs overlays do not require rebuilding the container. The default release
is Trixie for Debian and 3.25 for Alpine. Override these with `DEBIAN_RELEASE` and `ALPINE_RELEASE`,
respectively. Both distributions use `arm64` in build targets and artifact names; Distrobuilder uses
`aarch64` internally. The output directory defaults to `dist/` and can be overridden with
`OUTPUT=/path/to/output`.

Run `make clean` to remove generated BerryOS artifacts from the output directory.

Enable shell tracing for the build scripts with `DEBUG=1`, for example:

```sh
make alpine/arm64 DEBUG=1
```

To run the scripts manually, open a shell in the builder image:

```sh
docker compose run --rm builder bash
./scripts/build.sh alpine/arm64 3.25
```

The script defaults to `./dist`, which is mounted read-write from the host in the builder container.
Pass an output directory as the third argument to override it.

The scripts can also run directly as root in a Linux VM with the tools from the Dockerfile
installed, including Distrobuilder 3.2 or newer and genimage 18 or newer.

Build versions default to the current UTC date (`YYYY.MM.DD`). To produce a nightly build, set
`OS_VERSION=nightly`:

```sh
make all OS_VERSION=nightly
```

The build version, nightly build date and source commit are recorded in `/etc/rpi-issue` and
`issue.txt` on the boot partition.

Each build writes four files with the version in the filename, for example:

```text
berryos-alpine-3.25-arm64-20261231.img.xz
berryos-alpine-3.25-arm64-20261231-rootfs.tar.xz
berryos-alpine-3.25-arm64-20261231-packages.txt
berryos-alpine-3.25-arm64-20261231-checksums.txt
```

The rootfs archive contains the full boot and system trees before disk partitioning. It can be used
as a distrobuilder `rootfs-http` source for downstream images. The
`scripts/steps/30-package-image.sh` helper takes a prepared rootfs directory and an `.img` or
`.img.xz` output path, and assembles the FAT32 boot and ext4 root partitions with genimage:

```sh
sudo ./scripts/steps/30-package-image.sh alpine /path/to/rootfs /path/to/berryos.img
```

The rootfs templates use filesystem UUID placeholders on Alpine and PARTUUID placeholders on Debian
in `/etc/fstab` and the Pi kernel command line. The image packer resolves them for each image and
restores the input files afterwards. Debian keeps its firmware partition mounted at `/boot/firmware`
and Alpine uses `/boot`, so distribution kernel upgrades update the boot partition.

## Testing in QEMU

Use the standalone launcher to boot a local BerryOS or Raspberry Pi OS Lite `.img.xz` or `.img`
without flashing an SD card. On macOS, install the host tools with Homebrew:

```sh
brew install qemu mtools dtc xz
```

On Debian-based Linux hosts, install `qemu-system-arm`, `qemu-utils`, `mtools`,
`device-tree-compiler` and `xz-utils`.

```sh
./scripts/test-qemu.sh dist/berryos-alpine-3.25-arm64-20261231.img.xz
./scripts/test-qemu.sh dist/berryos-debian-trixie-arm64-20261231.img.xz
./scripts/test-qemu.sh /path/to/raspios-trixie-arm64-lite.img.xz
./scripts/test-qemu.sh --arch armhf /path/to/raspios-trixie-armhf-lite.img.xz
```

BerryOS image architecture is detected from its filename. Other images default to `arm64`; pass
`--arch armhf` for a 32-bit Raspberry Pi OS Lite image. The launcher selects these QEMU machines:

| Architecture | QEMU machine       |
| ------------ | ------------------ |
| `arm64`      | `raspi3b` (Pi 3 B) |
| `armv7`      | `raspi2b` (Pi 2 B) |
| `armhf`      | `raspi0` (Pi Zero) |

QEMU boots the kernel and device tree extracted from a temporary copy of the image's boot partition;
an initramfs is loaded when present. The temporary SD card is resized to 4 GiB by default; override
it with `--disk-size 8G` or `--disk-size 512M`. Sizes must be powers of two, and the selected size
must fit the input image; QEMU rejects non-power-of-two SD card sizes. BerryOS images are seeded
with DHCP for QEMU's USB network interface (`usb0`); other images keep their existing configuration.
The launcher adjusts the temporary device tree for the Pi 3 serial console and Pi Zero
power-management emulation. Each invocation starts a fresh instance. Press `Ctrl-A`, then `x`, to
quit and discard the temporary disk.

For an interactive BerryOS Alpine test, pass `docs/examples/alpine/qemu/user-data` as the second
argument. This seed enables password login on the serial console of the disposable test instance and
starts a serial getty on Alpine. You can also supply your own `user-data` file when launching a
BerryOS image. The test script currently supports seed overrides for BerryOS images only.

```sh
./scripts/test-qemu.sh dist/berryos-alpine-3.25-arm64-20261231.img.xz docs/examples/alpine/qemu/user-data
```

After cloud-init finishes, log in with `pi` / `berryos` and check its status:

```sh
cloud-init status --long
lsblk
ip addr
```

For SSH testing, include your public key in `user-data` and set `SSH_PORT=2222` when launching QEMU,
then connect with `ssh -p 2222 pi@127.0.0.1`.

QEMU uses software emulation and bypasses the Raspberry Pi firmware and its `config.txt` processing.
The first boot may take a few minutes, especially on the 32-bit boards. It is useful for checking
the kernel, root filesystem, cloud-init and userspace. Firmware, Wi-Fi, GPIO and other
hardware-specific behavior still require a physical Pi.

## Releases

BerryOS publishes independent dated and rolling nightly releases for each distribution. The upstream
base release is included in the release title and artifact names.

| Distribution | Dated release tag   | Nightly release tag                                                             |
| ------------ | ------------------- | ------------------------------------------------------------------------------- |
| Debian       | `debian/YYYY.MM.DD` | [`debian/nightly`](https://github.com/0rax/BerryOS/releases/tag/debian/nightly) |
| Alpine       | `alpine/YYYY.MM.DD` | [`alpine/nightly`](https://github.com/0rax/BerryOS/releases/tag/alpine/nightly) |

The GitHub Actions release workflow builds every supported architecture for the selected
distribution. Dated releases can be prepared manually by dispatching the `BerryOS Releases`
workflow. Rolling nightly releases are rebuilt daily at 02:00 UTC using the base releases defined in
the Makefile.

## Provisioning a device

Flash the `.img.xz` using Raspberry Pi Imager or another image writer. On the `bootfs` partition,
edit `user-data` to add an authorized SSH public key, and set the hostname and a unique instance ID
in `meta-data`. Ethernet uses DHCP by default. Edit `network-config` for a device's network and
Wi-Fi requirements.

The image starts with a locked `pi` account and no SSH keys. Supply a key before booting if you need
remote access. Cloud-init grows the last partition and filesystem, creates the user and generates
per-device SSH host keys.

The cloud-init configuration, Raspberry Pi kernel/firmware, networking and SSH packages are the
common base. Device-specific services are configured after flashing.

## Source layout

- `alpine/alpine.yaml` and `debian/debian.yaml` define the packages, repositories and
  distribution-specific build actions.
- `alpine/rootfs/` and `debian/rootfs/` mirror their destinations in the installed filesystem,
  including distribution-specific cloud-init defaults. Distrobuilder copies the selected tree before
  the post-files actions.
- `cloud-init/` contains the shared seed files copied onto either boot partition.
- `scripts/common.sh` provides shared logging and optional shell tracing.
- `scripts/build.sh` orchestrates the numbered build steps and manages their temporary workspace.
- `scripts/steps/10-bootstrap.sh` builds the root filesystem with Distrobuilder.
- `scripts/steps/20-prepare-rootfs.sh` prepares and validates the root filesystem, then exports the
  rootfs archive and package manifest to `dist/`.
- `scripts/steps/30-package-image.sh` uses `genimage.cfg` to assemble and compress the Pi image
  directly into `dist/`.
- `scripts/steps/40-checksums.sh` generates checksums for the artifacts in `dist/`.

## References

- [Original BerryOS](https://github.com/0rax/BerryOS)
- [Distrobuilder build-dir](https://linuxcontainers.org/distrobuilder/docs/latest/howto/build/)
- [genimage](https://github.com/pengutronix/genimage)
- [Cloud-init NoCloud](https://docs.cloud-init.io/en/latest/reference/datasources/nocloud.html)
- [QEMU Raspberry Pi machines](https://www.qemu.org/docs/master/system/arm/raspi.html)

## Acknowledgements

This project has been heavily inspired by the work previously done by the team at
[Hypriot](https://github.com/hypriot) for their HypriotOS. It was the starting point of this project
and this project wouldn't exist without it.

The [RPi-Distro/pi-gen](https://github.com/RPi-Distro/pi-gen),
[RPi-Distro/raspi-config](https://github.com/RPi-Distro/raspi-config) &
[RPi-Distro/raspberrypi-sys-mods](https://github.com/RPi-Distro/raspberrypi-sys-mods/) projects have
also been very helpful when tackling some hardware specific issues and optimizing image creation.

To the team responsible for those great pieces of software, thank you !
