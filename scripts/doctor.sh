#!/usr/bin/env bash
# shellcheck disable=SC2015  # pass/warnc/failc always return 0: the || branch is intentional
# Read-only health check for the Hauru boot server and the lab node.
#
#   make doctor
#   DOCTOR_REMOTE=0 make doctor     # skip the (slow) SSH checks on the node
#
# Exits non-zero if a hard requirement is missing. Warnings are informational:
# the rig can still boot without a static lease or a published image.
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config

FAILS=0
WARNS=0
pass() { printf '  %s[ok]%s   %s\n' "${C_OK}" "${C_OFF}" "$*"; }
warnc() { WARNS=$((WARNS + 1)); printf '  %s[warn]%s %s\n' "${C_WARN}" "${C_OFF}" "$*"; }
failc() { FAILS=$((FAILS + 1)); printf '  %s[fail]%s %s\n' "${C_ERR}" "${C_OFF}" "$*"; }
section() { printf '\n%s%s%s\n' "${C_INFO}" "$*" "${C_OFF}"; }
has() { command -v "$1" >/dev/null 2>&1; }

DOCTOR_REMOTE="${DOCTOR_REMOTE:-1}"
SSH_KEY="${REPO_ROOT}/secrets/id_ed25519_rig"

section "Configuration"
[ -n "${RIG_MAC}" ] && pass "static reservation: ${RIG_MAC} -> ${RIG_IP}" \
    || warnc "RIG_MAC is empty; the rig gets a dynamic lease (run 'make leases')"
[ -n "${LAB_IFACE}" ] && pass "lab interface: ${LAB_IFACE} (${LAB_IP}/${LAB_PREFIX})" \
    || failc "LAB_IFACE is empty"
if ip link show "${LAB_IFACE}" >/dev/null 2>&1; then
    if grep -q "${LAB_IP}/" < <(ip -4 -brief addr show dev "${LAB_IFACE}" 2>/dev/null); then
        pass "${LAB_IFACE} has ${LAB_IP}"
    else
        warnc "${LAB_IFACE} does not have ${LAB_IP} yet (run 'sudo make setup')"
    fi
else
    failc "interface ${LAB_IFACE} not found"
fi
DEF_ROUTE_IFACE="$(ip -4 route show default 2>/dev/null | awk '{print $5; exit}')"
if [ "${DEF_ROUTE_IFACE}" = "${LAB_IFACE}" ]; then
    failc "the lab interface carries the default route; move it to a dedicated NIC"
else
    pass "default route via ${DEF_ROUTE_IFACE:-<none>}, not the lab interface"
fi

section "Repository and build artifacts"
for tool in git python3 envsubst; do
    has "${tool}" && pass "${tool} found" || failc "missing ${tool}"
done
has docker && pass "docker found ($(docker info --format '{{.ServerVersion}}' 2>/dev/null || echo 'daemon unreachable'))" \
    || warnc "docker not found; 'make image' will not work here"
for file in "build/pxe/dnsmasq.conf" "build/pxe/exports" "build/tftp/menu.ipxe" \
            "build/tftp/pxelinux.cfg/default" "build/ansible/hosts.yml"; do
    [ -f "${REPO_ROOT}/${file}" ] && pass "${file}" || warnc "${file} missing (run 'make render')"
done

IMAGE_TAR="${BUILD_DIR}/images/${IMAGE_NAME}/rootfs.tar"
[ -f "${IMAGE_TAR}" ] && pass "image tarball: $(du -h "${IMAGE_TAR}" | cut -f1)" \
    || warnc "image tarball missing (run 'make image')"

section "Hauru services"
DNSMASQ_BIN="$(command -v dnsmasq 2>/dev/null || true)"
if [ -z "${DNSMASQ_BIN}" ] && [ -x /usr/sbin/dnsmasq ]; then
    DNSMASQ_BIN=/usr/sbin/dnsmasq
fi
[ -n "${DNSMASQ_BIN}" ] && pass "dnsmasq installed (${DNSMASQ_BIN})" || failc "dnsmasq not installed"
if [ -f /etc/dnsmasq.d/rig.conf ]; then
    if [ -n "${DNSMASQ_BIN}" ] && "${DNSMASQ_BIN}" --test -C /etc/dnsmasq.d/rig.conf >/dev/null 2>&1; then
        pass "/etc/dnsmasq.d/rig.conf parses"
    else
        failc "/etc/dnsmasq.d/rig.conf is invalid or unreadable"
    fi
else
    warnc "/etc/dnsmasq.d/rig.conf not installed (run 'sudo make setup')"
fi
systemctl is-active --quiet dnsmasq && pass "dnsmasq running" || warnc "dnsmasq not running"
systemctl is-active --quiet nfs-server && pass "nfs-server running" || warnc "nfs-server not running"
grep -q "${LAB_IP}:69" < <(ss -lun 2>/dev/null) && pass "TFTP listening on ${LAB_IP}:69" \
    || warnc "TFTP not listening on ${LAB_IP}:69"
# dnsmasq lie le DHCP sur 0.0.0.0%<iface>:67 (bind-dynamic), pas sur
# l'adresse 10.42.0.1:67 : accepter les deux formes.
grep -qE "(${LAB_IP}|0\.0\.0\.0%${LAB_IFACE}):67" < <(ss -lun 2>/dev/null) \
    && pass "DHCP listening on ${LAB_IFACE}:67" \
    || warnc "DHCP not listening on ${LAB_IFACE}:67"

if [ -f /etc/exports.d/rig.exports ]; then
    pass "/etc/exports.d/rig.exports present"
    grep -q "${IMAGE_ROOT}" /etc/exports.d/rig.exports && pass "image tree exported" \
        || failc "image tree missing from exports"
    grep -q "${STATE_ROOT}" /etc/exports.d/rig.exports && pass "state tree exported" \
        || failc "state tree missing from exports"
else
    warnc "/etc/exports.d/rig.exports not installed"
fi

section "Firewall and routing"
ZONE="$(firewall-cmd --get-zone-of-interface="${LAB_IFACE}" 2>/dev/null | head -1 || true)"
[ "${ZONE}" = "trusted" ] && pass "${LAB_IFACE} is in the trusted zone" \
    || warnc "${LAB_IFACE} zone is '${ZONE:-unknown}', expected 'trusted'"
if [ "${ENABLE_NAT}" = "1" ]; then
    [ "$(sysctl -n net.ipv4.ip_forward 2>/dev/null)" = "1" ] && pass "IPv4 forwarding enabled" \
        || warnc "IPv4 forwarding disabled (run 'sudo make setup')"
    [ -n "${DEF_ROUTE_IFACE}" ] && firewall-cmd --zone="$(firewall-cmd --get-zone-of-interface="${DEF_ROUTE_IFACE}" 2>/dev/null | head -1)" --query-masquerade >/dev/null 2>&1 \
        && pass "masquerade enabled on ${DEF_ROUTE_IFACE}" \
        || warnc "masquerade not confirmed on the uplink"
fi

section "TFTP tree"
for file in menu.ipxe pxelinux.0 undionly.kpxe ipxe.efi; do
    if [ -f "${TFTP_ROOT}/${file}" ]; then
        pass "${file}"
    elif [ "${file}" = "ipxe.efi" ] || [ "${file}" = "undionly.kpxe" ]; then
        warnc "${file} missing (BIOS/UEFI fallback may not work)"
    else
        failc "${file} missing from ${TFTP_ROOT}"
    fi
done
for file in vmlinuz initrd.img; do
    if [ -f "${TFTP_ROOT}/images/${IMAGE_NAME}/${file}" ]; then
        pass "images/${IMAGE_NAME}/${file} ($(du -h "${TFTP_ROOT}/images/${IMAGE_NAME}/${file}" | cut -f1))"
    else
        warnc "images/${IMAGE_NAME}/${file} missing (run 'sudo make publish')"
    fi
done

section "Published root"
PUBLISHED="${IMAGE_ROOT}/${IMAGE_NAME}/rootfs"
if [ -d "${PUBLISHED}" ]; then
    if [ "$(stat -c %u "${PUBLISHED}/etc/shadow" 2>/dev/null || echo x)" = "0" ]; then
        pass "published rootfs ownership is root (uid 0)"
    else
        failc "published rootfs is not root-owned; re-run 'sudo make publish'"
    fi
    [ -u "${PUBLISHED}/usr/bin/sudo" ] && pass "setuid bits preserved" \
        || failc "setuid bits lost in ${PUBLISHED}"
    [ -f "${PUBLISHED}/etc/overlayroot.conf" ] && pass "overlayroot configured" \
        || failc "overlayroot.conf missing from published root"
else
    warnc "${PUBLISHED} not published yet (run 'sudo make publish')"
fi
if [ -d "${STATE_ROOT}/${RIG_NAME}" ]; then
    pass "state export: ${STATE_ROOT}/${RIG_NAME} (uid $(stat -c %u "${STATE_ROOT}/${RIG_NAME}"))"
else
    warnc "state export missing for ${RIG_NAME}"
fi

section "Node reachability"
if timeout 3 bash -c "exec 3<>/dev/tcp/${RIG_IP}/${SSH_PORT}" 2>/dev/null; then
    pass "${RIG_IP}:${SSH_PORT} accepts TCP connections"
else
    warnc "${RIG_IP}:${SSH_PORT} unreachable (node off, still booting, or not provisioned)"
fi

if [ "${DOCTOR_REMOTE}" != "0" ] && timeout 3 bash -c "exec 3<>/dev/tcp/${RIG_IP}/${SSH_PORT}" 2>/dev/null; then
    if [ ! -r "${SSH_KEY}" ]; then
        warnc "node checks skipped: no SSH key (${SSH_KEY#"${REPO_ROOT}/"})"
    else
        # One SSH session: the stable read-only image adds ~25 s of logind
        # timeout before the command runs, hence the generous outer timeout.
        remote_cmd="$(cat <<'REMOTE'
printf 'ROOT=%s\n' "$(findmnt -n -o FSTYPE / 2>/dev/null)"
sudo -n sh -c 'if [ -w /var/lib ]; then echo VARLIB_RW=1; else echo VARLIB_RW=0; fi' 2>/dev/null || echo VARLIB_RW=0
printf 'LOGIND=%s\n' "$(systemctl is-active systemd-logind 2>/dev/null)"
printf 'IMAGE=%s\n' "$(tr '\n' ' ' </etc/rig-release 2>/dev/null)"
REMOTE
)"
        remote_out="$(timeout 60 ssh -i "${SSH_KEY}" \
            -o IdentitiesOnly=yes -o BatchMode=yes \
            -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -o ConnectTimeout=5 -o LogLevel=ERROR \
            -p "${SSH_PORT}" "${LAB_USER}@${RIG_IP}" "${remote_cmd}" 2>/dev/null || true)"
        root_fs="$(printf '%s\n' "${remote_out}" | sed -n 's/^ROOT=//p' | head -1)"
        varlib_rw="$(printf '%s\n' "${remote_out}" | sed -n 's/^VARLIB_RW=//p' | head -1)"
        logind="$(printf '%s\n' "${remote_out}" | sed -n 's/^LOGIND=//p' | head -1)"
        node_image="$(printf '%s\n' "${remote_out}" | sed -n 's/^IMAGE=//p' | head -1)"

        if [ "${root_fs}" = "overlay" ]; then
            pass "node / is the ephemeral overlay"
        elif [ -n "${root_fs}" ]; then
            failc "node / is ${root_fs}, not overlay: overlayroot inactive (see docs/INCIDENT-2026-12-01-overlayroot.md)"
        else
            failc "node remote check returned nothing (SSH/PAM failure or timeout)"
        fi
        if [ "${varlib_rw}" = "1" ]; then
            pass "node /var/lib is writable"
        else
            failc "node /var/lib is read-only: logind fails and every SSH session pays ~25 s"
        fi
        if [ "${logind}" = "active" ]; then
            pass "node systemd-logind is active"
        else
            failc "node systemd-logind is ${logind:-unknown} (see docs/troubleshooting.md)"
        fi
        [ -n "${node_image}" ] && pass "node image: ${node_image}"
    fi
elif [ "${DOCTOR_REMOTE}" = "0" ]; then
    pass "node SSH checks skipped (DOCTOR_REMOTE=0)"
fi

printf '\n%s\n' "Summary: ${FAILS} failure(s), ${WARNS} warning(s)"
[ "${FAILS}" -eq 0 ] || exit 1
