#!/usr/bin/env bash
# Show the DHCP leases dnsmasq handed out on the lab segment.
#
#   make leases
#
# Use the MAC of the rig to fill RIG_MAC in config/rig.env, then re-render and
# reload dnsmasq for a stable address and DNS name.
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config

LEASE_FILE='/var/lib/dnsmasq/dnsmasq.leases'
if [ ! -r "${LEASE_FILE}" ]; then
    if command -v sudo >/dev/null 2>&1 && sudo -n test -r "${LEASE_FILE}" 2>/dev/null; then
        LEASES="$(sudo cat "${LEASE_FILE}")"
    else
        die "cannot read ${LEASE_FILE}; run 'sudo cat ${LEASE_FILE}'"
    fi
else
    LEASES="$(cat "${LEASE_FILE}")"
fi

if [ -z "${LEASES}" ]; then
    info "no leases yet — is the rig powered on with PXE enabled?"
    exit 0
fi

printf '%-6s %-18s %-16s %-24s %s\n' "AGE" "MAC" "IP" "HOSTNAME" "CLIENT-ID"
now="$(date +%s)"
while read -r expiry mac ip hostname clientid; do
    [ -n "${expiry}" ] || continue
    age=$(( (expiry - now) / 3600 ))
    [ "${age}" -lt 0 ] && age=0
    printf '%-6s %-18s %-16s %-24s %s\n' "${age}h" "${mac}" "${ip}" "${hostname:-<none>}" "${clientid:-<none>}"
done <<< "${LEASES}"

printf '\nstatic reservation: %s -> %s (%s)\n' "${RIG_MAC:-<unset>}" "${RIG_IP}" "${RIG_NAME}.${LAB_DOMAIN}"
if [ -z "${RIG_MAC}" ]; then
    warn "set RIG_MAC in config/rig.env, then: make render && sudo make setup"
fi
