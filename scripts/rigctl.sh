#!/usr/bin/env bash
# Control the lab node from Hauru: status, ssh, logs, reboot, power.
#
#   make status | make ssh | make logs | make reboot
#   make power ACTION=on|off|cycle|status
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config

KEY="${REPO_ROOT}/secrets/id_ed25519_rig"
KNOWN_HOSTS="${BUILD_DIR}/known_hosts"
TARGET="${LAB_USER}@${RIG_IP}"
SSH_OPTS=(
    -i "${KEY}"
    -o IdentitiesOnly=yes
    -o StrictHostKeyChecking=accept-new
    -o UserKnownHostsFile="${KNOWN_HOSTS}"
    -o ConnectTimeout=5
    -o ServerAliveInterval=15
    -o LogLevel=ERROR
    -o BatchMode=yes
    -p "${SSH_PORT}"
)

install -d -m 0755 "${BUILD_DIR}"

need_key() {
    [ -r "${KEY}" ] || die "missing SSH key ${KEY#"${REPO_ROOT}/"}; run 'make keys' and rebuild the image"
}

ping_node() {
    command -v ping >/dev/null 2>&1 || return 1
    ping -c 1 -W 1 "${RIG_IP}" >/dev/null 2>&1
}

ssh_node() {
    need_key
    # -n : ne pas laisser ssh attendre stdin pour une commande non interactive
    # (make status se bloquait après le ping sans cette option).
    # RIG_SSH_STDIN=1 : cas où le script distant est fourni sur stdin (make slots).
    local stdin_opts=(-n)
    [ "${RIG_SSH_STDIN:-0}" = "1" ] && stdin_opts=()
    # shellcheck disable=SC2029  # remote command is expanded server-side on purpose
    ssh "${SSH_OPTS[@]}" "${stdin_opts[@]}" "${TARGET}" "$@"
}

ssh_probe() {
    # Une commande qui ne produit aucune sortie (true, :) laisse parfois le
    # canal SSH ouvert sur ce noeud NFS ; echo force un aller-retour de données.
    ssh_node 'echo ok >/dev/null'
}

power_hook() {
    local action=$1 hook="${REPO_ROOT}/power/hook"
    if [ -x "${hook}" ]; then
        "${hook}" "${action}"
        return
    fi
    cat >&2 <<EOF
No power hook installed.

This rig has no BMC/IPMI. To switch it remotely, wire a smart plug (Tasmota,
Shelly, Home Assistant, ...) and provide ${hook#"${REPO_ROOT}/"}:

    cp power/hook.example.sh power/hook
    chmod +x power/hook
    # edit the URL / credentials, then:
    make power ACTION=on

Without a hook, use the physical power button; PXE + diskless means there is
nothing to configure on the rig itself.
EOF
    exit 3
}

action="${1:-status}"
[ $# -gt 0 ] && shift || true

case "${action}" in
    status)
        if ping_node; then
            ok "${RIG_NAME} answers ping (${RIG_IP})"
        else
            warn "${RIG_NAME} does not answer ping (${RIG_IP}) — off, still booting, or firewalled"
        fi
        if [ -r "${KEY}" ] && ssh_probe 2>/dev/null; then
            printf '\n'
            ssh_node 'rig-info 2>/dev/null || (hostname; uptime; ip -4 -brief addr)'
        else
            warn "SSH to ${TARGET} failed (key ${KEY#"${REPO_ROOT}/"}, port ${SSH_PORT})"
            exit 2
        fi
        ;;
    ssh)
        need_key
        if [ $# -eq 0 ]; then
            exec ssh "${SSH_OPTS[@]}" -t "${TARGET}"
        fi
        ssh_node "$@"
        ;;
    logs)
        ssh_node "sudo journalctl -b --no-pager -n ${1:-120}"
        ;;
    reboot)
        info "rebooting ${RIG_NAME}"
        ssh_node 'sudo systemctl reboot' || true
        ;;
    wait)
        timeout="${1:-180}"
        info "waiting up to ${timeout}s for ${RIG_NAME} to accept SSH"
        deadline=$((SECONDS + timeout))
        while [ ${SECONDS} -lt ${deadline} ]; do
            if [ -r "${KEY}" ] && ssh_probe 2>/dev/null; then
                ok "${RIG_NAME} is up"
                exit 0
            fi
            sleep 3
        done
        die "timeout waiting for ${RIG_NAME}"
        ;;
    power)
        power_hook "${1:-status}"
        ;;
    *)
        die "usage: rigctl.sh {status|ssh|logs|reboot|wait|power} [args]"
        ;;
esac
