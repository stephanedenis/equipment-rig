# syntax=docker/dockerfile:1
#
# Diskless Debian root filesystem for the GW-B856D lab node.
#
# This is *not* a container image: the filesystem is exported as a tarball,
# unpacked by `make publish` on Hauru and served read-only over NFS. Keeping
# `docker export` as the transport means the image can be built without root
# on the workstation, while ownership (uid 0) is preserved in the tar stream.
#
# Build with `make image`; do not `docker run` this image in production.

ARG DEBIAN_SUITE=trixie
FROM debian:${DEBIAN_SUITE}-slim

ARG DEBIAN_SUITE

ARG DEBIAN_MIRROR=http://deb.debian.org/debian
ARG DEBIAN_COMPONENTS="main contrib non-free-firmware"

# Build metadata and node identity are declared *after* the package layer so
# that a new BUILD_DATE (every `make image`) does not invalidate 559 MB of
# downloaded packages. Only the small configuration layer is rebuilt.
ENV DEBIAN_FRONTEND=noninteractive \
    LC_ALL=C.UTF-8 \
    LANG=C.UTF-8 \
    TZ=UTC

SHELL ["/bin/bash", "-c"]

# ---------------------------------------------------------------------------
# 1. Package sources
# ---------------------------------------------------------------------------
RUN set -eux; \
    # Only rewrite the first (main) stanza: the security stanza must keep \
    # its debian-security URI. GNU sed "0,/re/" targets the first match. \
    sed -i -E \
      -e "0,/^URIs:.*/s||URIs: ${DEBIAN_MIRROR}|" \
      -e "0,/^Components: main$/s||Components: ${DEBIAN_COMPONENTS}|" \
      /etc/apt/sources.list.d/debian.sources; \
    # Keep maintainer scripts from starting daemons inside the build.
    printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; \
    chmod 0755 /usr/sbin/policy-rc.d; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates; \
    rm -rf /var/lib/apt/lists/*

# ---------------------------------------------------------------------------
# 2. Packages
# ---------------------------------------------------------------------------
COPY image/packages.txt /tmp/packages.txt

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      $(grep -vE '^[[:space:]]*(#|$)' /tmp/packages.txt | tr '\n' ' '); \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/* /tmp/packages.txt /var/cache/apt/archives/*.deb

# ---------------------------------------------------------------------------
# 3. Node configuration overlay
# ---------------------------------------------------------------------------
ARG BUILD_DATE=unknown
ARG GIT_SHA=unknown
ARG IMAGE_NAME=trixie
ARG RIG_NAME=gw-b856d
ARG LAB_DOMAIN=lab.rig
ARG LAB_IP=10.42.0.1
ARG LAB_USER=lab
ARG LAB_UID=1100
ARG LAB_GID=1100
ARG TIMEZONE=UTC

COPY image/overlay/ /
COPY image/keys/authorized_keys /tmp/authorized_keys

RUN set -eux; \
    # --- identity of the lab account -------------------------------------
    groupadd -f plugdev; groupadd -f dialout; groupadd -f video; \
    groupadd --gid "${LAB_GID}" "${LAB_USER}"; \
    useradd --uid "${LAB_UID}" --gid "${LAB_GID}" --create-home \
            --shell /bin/bash --groups sudo,dialout,plugdev,video "${LAB_USER}"; \
    passwd -l "${LAB_USER}" >/dev/null; \
    install -d -m 0700 -o "${LAB_USER}" -g "${LAB_USER}" "/home/${LAB_USER}/.ssh"; \
    install -m 0600 -o "${LAB_USER}" -g "${LAB_USER}" /tmp/authorized_keys "/home/${LAB_USER}/.ssh/authorized_keys"; \
    rm -f /tmp/authorized_keys; \
    # --- SSH host keys (regenerated on every image build; see docs) ------
    ssh-keygen -A; \
    # --- machine-id is regenerated on each boot (root is ephemeral) ------
    : > /etc/machine-id; \
    rm -f /var/lib/dbus/machine-id; ln -s /etc/machine-id /var/lib/dbus/machine-id; \
    # --- render build-time values ----------------------------------------
    printf '%s\n' "${RIG_NAME}" > /etc/hostname; \
    # /etc/hosts and /etc/resolv.conf are read-only bind mounts in the Docker
    # build container. rig-bootstrap.service writes them early at boot.
    sed -i -e "s|@LAB_IP@|${LAB_IP}|g" \
           -e "s|@RIG_NAME@|${RIG_NAME}|g" \
           -e "s|@LAB_DOMAIN@|${LAB_DOMAIN}|g" \
           /etc/fstab /etc/motd /usr/local/sbin/rig-bootstrap; \
    ln -sf "/usr/share/zoneinfo/${TIMEZONE}" /etc/localtime; \
    printf '%s\n' "${TIMEZONE}" > /etc/timezone; \
    # --- metadata ---------------------------------------------------------
    printf 'image=%s\nsuite=%s\nbuild_date=%s\ngit_sha=%s\n' \
      "${IMAGE_NAME}" "${DEBIAN_SUITE}" "${BUILD_DATE}" "${GIT_SHA}" > /etc/rig-release; \
    # --- immutable bits ---------------------------------------------------
    chmod 0755 /usr/local/bin/rig-info /usr/local/sbin/rig-bootstrap; \
    chmod 0440 /etc/sudoers.d/90-lab; \
    # Git does not track 0600 vs 0644: normalise the overlay files so a build
    # from a fresh clone is identical to a build from the author's checkout.
    chmod 0644 /etc/fstab /etc/motd /etc/overlayroot.conf \
      /etc/apt/apt.conf.d/99-rig /etc/default/zramswap \
      /etc/initramfs-tools/conf.d/rig.conf /etc/profile.d/rig-tools.sh \
      /etc/security/limits.d/90-rig.conf /etc/ssh/sshd_config.d/10-rig.conf \
      /etc/sysctl.d/90-rig-node.conf /etc/systemd/journald.conf.d/rig.conf \
      /etc/systemd/network/*.network /etc/systemd/timesyncd.conf.d/rig.conf \
      /etc/systemd/system/rig-bootstrap.service /etc/udev/rules.d/99-rig-fpga.rules; \
    install -d -m 0755 /var/lib/rig; \
    # --- enable units without a running systemd --------------------------
    systemctl --root=/ enable \
      ssh.service \
      systemd-networkd.service \
      systemd-timesyncd.service \
      zramswap.service \
      rig-bootstrap.service \
      serial-getty@ttyS0.service; \
    # --- initramfs with NFS + overlayroot --------------------------------
    update-initramfs -u -k all; \
    # --- remove build-only artifacts -------------------------------------
    rm -f /usr/sbin/policy-rc.d; \
    rm -rf /tmp/* /var/tmp/* /var/log/*.log /var/log/apt /var/cache/apt/* /var/lib/apt/lists/*; \
    rm -f /.dockerenv

# Fail the build early if the pieces a diskless boot needs are missing.
RUN set -eux; \
    test -f /boot/vmlinuz-$(ls /lib/modules | sort -V | tail -1); \
    test -f /boot/initrd.img-$(ls /lib/modules | sort -V | tail -1); \
    test -f /usr/share/initramfs-tools/hooks/overlayroot; \
    install -d -m 0755 /run/sshd; \
    sshd -t; \
    visudo -cf /etc/sudoers.d/90-lab; \
    grep -q '^overlayroot="tmpfs"' /etc/overlayroot.conf

LABEL org.opencontainers.image.title="equipment-rig diskless rootfs" \
      org.opencontainers.image.description="Debian ${DEBIAN_SUITE} root filesystem for the GW-B856D FPGA lab node (NFS root + tmpfs overlay)" \
      org.opencontainers.image.source="https://github.com/stephanedenis/equipment-rig" \
      org.opencontainers.image.revision="${GIT_SHA}" \
      org.opencontainers.image.created="${BUILD_DATE}"
