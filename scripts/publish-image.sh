#!/usr/bin/env bash
# Publish the built root filesystem and boot files into /srv/rig.
#
#   sudo make publish
#
# This is the step that needs root: `docker export` produces a tar whose
# entries are owned by uid/gid 0, and only root can restore that ownership on
# the host. The repository stays root-free for build and lint.
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config
validate_config || true
need_root publish

require_build_artifact "${BUILD_DIR}/images/${IMAGE_NAME}/rootfs.tar"
require_build_artifact "${BUILD_DIR}/images/${IMAGE_NAME}/boot/vmlinuz"
require_build_artifact "${BUILD_DIR}/images/${IMAGE_NAME}/boot/initrd.img"

[[ "${IMAGE_NAME}" =~ ^[a-z0-9][a-z0-9._-]*$ ]] || die "unsafe IMAGE_NAME: ${IMAGE_NAME}"
case "${IMAGE_ROOT}" in
    /*) ;;
    *) die "IMAGE_ROOT must be an absolute path: ${IMAGE_ROOT}" ;;
esac

BASE="$(realpath -m -- "${IMAGE_ROOT}")"
TARGET="$(realpath -m -- "${IMAGE_ROOT}/${IMAGE_NAME}/rootfs")"
[ "${BASE}" != "/" ] || die "refusing to use / as IMAGE_ROOT"
case "${TARGET}" in
    "${BASE}"/*/rootfs) ;;
    *) die "refusing to touch unexpected path: ${TARGET}" ;;
esac

if timeout 2 bash -c "exec 3<>/dev/tcp/${RIG_IP}/22" 2>/dev/null; then
    warn "${RIG_NAME} is online; reboot it right after publication to avoid mixing image versions"
fi

info "publishing ${IMAGE_NAME} to ${TARGET}"
printf '    replacing: %s (previous kept as rootfs.prev)\n' "${TARGET}"

install -d -m 0755 "${BASE}" "${BASE}/${IMAGE_NAME}" "${TFTP_ROOT}/images/${IMAGE_NAME}"
install -d -m 0755 "${STATE_ROOT}"

# --- root filesystem -------------------------------------------------------
# Keep exactly one previous generation for rollback, then extract the new tree.
rm -rf -- "${TARGET}.prev"
if [ -d "${TARGET}" ]; then
    mv -- "${TARGET}" "${TARGET}.prev"
fi
install -d -m 0755 "${TARGET}"
if ! tar -xpf "${BUILD_DIR}/images/${IMAGE_NAME}/rootfs.tar" -C "${TARGET}" --numeric-owner; then
    rm -rf -- "${TARGET}"
    if [ -d "${TARGET}.prev" ]; then mv -- "${TARGET}.prev" "${TARGET}"; fi
    die "extraction failed; previous image restored"
fi

# Docker excludes bind-mounted runtime files from `docker export`:
# /etc/hosts, /etc/hostname, /etc/resolv.conf and /etc/machine-id are missing
# from the tar. Recreate them here so systemd sees a hostname from the first
# second of boot; rig-bootstrap.service refreshes them again later.
rm -f -- "${TARGET}/.dockerenv"
printf '%s\n' "${RIG_NAME}" > "${TARGET}/etc/hostname"
printf '127.0.0.1\tlocalhost\n127.0.1.1\t%s.%s %s\n::1\tlocalhost ip6-localhost ip6-loopback\n' \
    "${RIG_NAME}" "${LAB_DOMAIN}" "${RIG_NAME}" > "${TARGET}/etc/hosts"
printf 'nameserver %s\nsearch %s\noptions timeout:2 attempts:2\n' \
    "${LAB_IP}" "${LAB_DOMAIN}" > "${TARGET}/etc/resolv.conf"
# Stable machine-id for this published image (systemd would otherwise generate
# a new one on every boot, changing DHCP client IDs and journal identity).
{ od -An -N16 -tx1 /dev/urandom | tr -d ' \n'; printf '\n'; } > "${TARGET}/etc/machine-id"
chmod 0644 "${TARGET}/etc/hostname" "${TARGET}/etc/hosts" "${TARGET}/etc/resolv.conf" "${TARGET}/etc/fstab"
chmod 0444 "${TARGET}/etc/machine-id"

# --- boot files ------------------------------------------------------------
install -m 0644 "${BUILD_DIR}/images/${IMAGE_NAME}/boot/vmlinuz"    "${TFTP_ROOT}/images/${IMAGE_NAME}/vmlinuz"
install -m 0644 "${BUILD_DIR}/images/${IMAGE_NAME}/boot/initrd.img" "${TFTP_ROOT}/images/${IMAGE_NAME}/initrd.img"
# SELinux : dnsmasq_t lit le TFTP uniquement sous le type tftpdir_t.
if command -v chcon >/dev/null 2>&1; then
    chcon -R -t tftpdir_t "${TFTP_ROOT}" 2>/dev/null || true
fi

# --- rendered boot menu (if `make render` has run) -------------------------
if [ -f "${BUILD_DIR}/tftp/menu.ipxe" ]; then
    install -m 0644 "${BUILD_DIR}/tftp/menu.ipxe" "${TFTP_ROOT}/menu.ipxe"
fi
if [ -f "${BUILD_DIR}/tftp/pxelinux.cfg/default" ]; then
    install -d -m 0755 "${TFTP_ROOT}/pxelinux.cfg"
    install -m 0644 "${BUILD_DIR}/tftp/pxelinux.cfg/default" "${TFTP_ROOT}/pxelinux.cfg/default"
fi
# Le menu et les chargeurs viennent d'être réinstallés : leur contexte par
# défaut est var_t, que dnsmasq_t ne peut pas lire. Refaire le label ici.
if command -v chcon >/dev/null 2>&1; then
    chcon -R -t tftpdir_t "${TFTP_ROOT}" 2>/dev/null || true
fi

# --- persistent, writable per-node state ----------------------------------
STATE="${STATE_ROOT}/${RIG_NAME}"
install -d -m 0770 "${STATE}"
for dir in tools work artifacts logs; do
    install -d -m 0775 "${STATE}/${dir}"
done
install -d -m 0775 "${STATE}/tools/bin"
chown -R "${LAB_UID}:${LAB_GID}" "${STATE}"

# --- SELinux: exported trees ------------------------------------------------
# nfsd_t lit public_content_t ; l'état inscriptible reste public_content_rw_t.
if command -v chcon >/dev/null 2>&1; then
    chcon -R -t public_content_t "${IMAGE_ROOT}" 2>/dev/null || true
    chcon -R -t public_content_rw_t "${STATE_ROOT}" 2>/dev/null || true
fi

# --- sanity checks ---------------------------------------------------------
[ -x "${TARGET}/usr/bin/ssh" ]                 || die "published rootfs has no sshd"
[ -f "${TARGET}/etc/overlayroot.conf" ]        || die "published rootfs is missing overlayroot.conf"
[ "$(stat -c %u "${TARGET}/etc/shadow")" = "0" ] || die "published rootfs ownership is wrong (not uid 0)"
[ -u "${TARGET}/usr/bin/sudo" ]                || die "published rootfs lost the setuid bit on sudo"
[ -s "${TARGET}/etc/hostname" ]                || die "published rootfs has no hostname"
[ -f "${TARGET}/etc/hosts" ]                   || die "published rootfs has no /etc/hosts"
[ -f "${TARGET}/etc/resolv.conf" ]             || die "published rootfs has no /etc/resolv.conf"
[ ! -e "${TARGET}/.dockerenv" ]                || die "docker marker leaked into the published rootfs"

if systemctl is-active --quiet nfs-server 2>/dev/null && [ -f /etc/exports.d/rig.exports ]; then
    exportfs -ra
    ok "NFS exports refreshed"
else
    warn "nfs-server is not running; run 'sudo make setup' or 'systemctl enable --now nfs-server'"
fi

ok "published"
printf '    rootfs : %s (%s)\n' "${TARGET}" "$(du -sh "${TARGET}" | cut -f1)"
printf '    tftp   : %s/images/%s\n' "${TFTP_ROOT}" "${IMAGE_NAME}"
printf '    state  : %s (uid %s)\n' "${STATE}" "${LAB_UID}"
info "next: reboot the rig and watch 'make logs'"
