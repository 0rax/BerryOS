OUTPUT      ?= $(CURDIR)/dist
SHELL       := /bin/bash
DEBUG       ?= 0
GIT_HASH    ?= $(shell git rev-parse HEAD 2>/dev/null || echo unknown)
BUILD_DATE  ?= $(shell date -u +%Y-%m-%d)
BUILD_DATE  := $(BUILD_DATE)
ifeq ($(strip $(OS_VERSION)),)
OS_VERSION  := $(subst -,.,$(BUILD_DATE))
endif

export OUTPUT DEBUG OS_VERSION BUILD_DATE GIT_HASH

ALPINE_RELEASE ?= 3.25
DEBIAN_RELEASE ?= trixie

ARCHITECTURES  := armhf armv7 arm64
ALPINE_TARGETS := $(addprefix alpine/,$(ARCHITECTURES))
DEBIAN_TARGETS := $(addprefix debian/,$(ARCHITECTURES))
IMAGE_TARGETS  := $(ALPINE_TARGETS) $(DEBIAN_TARGETS)

.DEFAULT_GOAL := all

all: alpine debian

alpine: $(ALPINE_TARGETS)
debian: $(DEBIAN_TARGETS)

$(ALPINE_TARGETS): RELEASE ?= $(ALPINE_RELEASE)
$(DEBIAN_TARGETS): RELEASE ?= $(DEBIAN_RELEASE)

$(IMAGE_TARGETS):
	docker compose run --rm --no-tty builder \
	    ./scripts/build.sh "$@" "$(RELEASE)"

clean:
	@test -n "$(OUTPUT)"
	rm -f -- "$(OUTPUT)"/berryos-*.img.xz "$(OUTPUT)"/berryos-*-rootfs.tar.xz \
	    "$(OUTPUT)"/berryos-*-packages.txt "$(OUTPUT)"/berryos-*-checksums.txt

setup-builder:
	@set -e; \
	arch=$$(docker info --format '{{.Architecture}}'); \
	case "$$arch" in \
		aarch64|arm64) emulators=arm ;; \
		x86_64|amd64) emulators=arm,arm64 ;; \
		*) echo "Unsupported Docker architecture: $$arch" >&2; exit 1 ;; \
	esac; \
	docker run --privileged --rm tonistiigi/binfmt --install "$$emulators"
	docker compose build builder

prepare-release:
	@set -e; \
	case "$(DISTRO)" in \
		alpine) base_release="$(ALPINE_RELEASE)" ;; \
		debian) base_release="$(DEBIAN_RELEASE)" ;; \
		*) echo "Unsupported distribution: $(DISTRO)" >&2; exit 1 ;; \
	esac; \
	if [ "$(OS_VERSION)" != nightly ] && ! echo "$(OS_VERSION)" | grep -Eq '^[0-9]{4}\.[0-9]{2}\.[0-9]{2}$$'; then \
		echo "Invalid BerryOS version: $(OS_VERSION)" >&2; exit 1; \
	fi; \
	variant="$(DISTRO) $$base_release $(OS_VERSION)"; \
	if [ "$(OS_VERSION)" = nightly ]; then variant="$$variant ($(BUILD_DATE))"; fi; \
	printf 'base_release=%s\n' "$$base_release"; \
	printf 'build_date=%s\n' "$(BUILD_DATE)"; \
	printf 'os_version=%s\n' "$(OS_VERSION)"; \
	printf 'tag_name=%s/%s\n' "$(DISTRO)" "$(OS_VERSION)"; \
	printf 'name=BerryOS %s\n' "$$(printf '%s\n' "$$variant" | perl -pe 's/(^|[\s(])([[:alpha:]])/$$1\u$$2/g')"

.PHONY: all alpine debian $(IMAGE_TARGETS) clean setup-builder prepare-release
