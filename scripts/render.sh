#!/usr/bin/env bash
# Render every host-side configuration file from config/rig.env.
#
#   make render
#
# Outputs (all git-ignored):
#   build/pxe/dnsmasq.conf          dnsmasq drop-in for /etc/dnsmasq.d/
#   build/pxe/exports               NFS exports drop-in
#   build/tftp/menu.ipxe            unified iPXE menu
#   build/tftp/pxelinux.cfg/default PXELINUX fallback
#   build/ansible/hosts.yml         Ansible inventory
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config
validate_config || true

require_cmd envsubst

VARS="$(template_vars)"
OUT_PXE="${BUILD_DIR}/pxe"
OUT_TFTP="${BUILD_DIR}/tftp"
OUT_ANSIBLE="${BUILD_DIR}/ansible"

install -d -m 0755 "${OUT_PXE}" "${OUT_TFTP}/pxelinux.cfg" \
    "${OUT_TFTP}/images/${IMAGE_NAME}" "${OUT_ANSIBLE}"

render() {
    local src=$1 dst=$2
    [ -r "${src}" ] || die "missing template: ${src}"
    envsubst "${VARS}" < "${src}" > "${dst}.tmp"
    mv "${dst}.tmp" "${dst}"
    chmod 0644 "${dst}"
    printf '    %-52s -> %s\n' "${src#"${REPO_ROOT}/"}" "${dst#"${REPO_ROOT}/"}"
}

info "rendering configuration for ${RIG_NAME} (${RIG_IP})"
render "${REPO_ROOT}/pxe/dnsmasq.conf.in"        "${OUT_PXE}/dnsmasq.conf"
render "${REPO_ROOT}/pxe/exports.in"             "${OUT_PXE}/exports"
render "${REPO_ROOT}/pxe/menu.ipxe.in"           "${OUT_TFTP}/menu.ipxe"
render "${REPO_ROOT}/pxe/pxelinux.cfg.default.in" "${OUT_TFTP}/pxelinux.cfg/default"
render "${REPO_ROOT}/ansible/inventory/hosts.yml.in" "${OUT_ANSIBLE}/hosts.yml"

# The MAC reservation is optional until the first PXE attempt reveals the NIC.
if [ -n "${RIG_MAC}" ]; then
    printf '\n# Static lease for %s (rendered from RIG_MAC)\ndhcp-host=%s,%s,%s,%s\n' \
        "${RIG_NAME}" "${RIG_MAC}" "${RIG_NAME}" "${RIG_IP}" "${DHCP_LEASE}" \
        >> "${OUT_PXE}/dnsmasq.conf"
    ok "static lease: ${RIG_MAC} -> ${RIG_IP} (${RIG_NAME}.${LAB_DOMAIN})"
else
    printf '\n# RIG_MAC is empty: no static lease yet. Set RIG_MAC in config/rig.env.\n' \
        >> "${OUT_PXE}/dnsmasq.conf"
    warn "RIG_MAC empty: ${RIG_NAME} will use a dynamic lease until you set it"
fi

DNSMASQ_BIN="$(command -v dnsmasq 2>/dev/null || true)"
if [ -z "${DNSMASQ_BIN}" ] && [ -x /usr/sbin/dnsmasq ]; then
    DNSMASQ_BIN=/usr/sbin/dnsmasq
fi
if [ -n "${DNSMASQ_BIN}" ]; then
    if "${DNSMASQ_BIN}" --test -C "${OUT_PXE}/dnsmasq.conf" >/dev/null 2>&1; then
        ok "dnsmasq configuration parses"
    else
        warn "dnsmasq --test rejected the rendered configuration:"
        "${DNSMASQ_BIN}" --test -C "${OUT_PXE}/dnsmasq.conf" 2>&1 | sed 's/^/    /' || true
        exit 1
    fi
fi

info "done; next: make image / sudo make setup"
