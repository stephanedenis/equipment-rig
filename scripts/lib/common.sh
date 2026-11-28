#!/usr/bin/env bash
# Shared helpers for the equipment-rig scripts. Source this file, do not run it.
# shellcheck shell=bash

set -euo pipefail
umask 022

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONFIG_FILE="${RIG_CONFIG:-${REPO_ROOT}/config/rig.env}"
LOCAL_CONFIG="${RIG_LOCAL_CONFIG:-${REPO_ROOT}/config/rig.local.env}"
# shellcheck disable=SC2034  # used by the scripts that source this library
export BUILD_DIR="${REPO_ROOT}/build"

if [ -t 1 ]; then
    C_INFO=$'\033[1;34m'; C_OK=$'\033[1;32m'; C_WARN=$'\033[1;33m'; C_ERR=$'\033[1;31m'; C_OFF=$'\033[0m'
else
    C_INFO=''; C_OK=''; C_WARN=''; C_ERR=''; C_OFF=''
fi

info() { printf '%s==>%s %s\n' "${C_INFO}" "${C_OFF}" "$*"; }
ok()   { printf '%s  ok%s %s\n' "${C_OK}" "${C_OFF}" "$*"; }
warn() { printf '%swarn%s %s\n' "${C_WARN}" "${C_OFF}" "$*" >&2; }
die()  { printf '%serror%s %s\n' "${C_ERR}" "${C_OFF}" "$*" >&2; exit 1; }

require_cmd() {
    local cmd
    for cmd in "$@"; do
        command -v "${cmd}" >/dev/null 2>&1 || die "required command not found: ${cmd}"
    done
}

need_root() {
    [ "$(id -u)" -eq 0 ] || die "this command must run as root (try: sudo make $* )"
}

# Load config/rig.env and an optional local override. Values are exported so
# envsubst and child processes see them.
load_config() {
    [ -r "${CONFIG_FILE}" ] || die "missing config file: ${CONFIG_FILE}"
    set -a
    # shellcheck disable=SC1090
    . "${CONFIG_FILE}"
    if [ -r "${LOCAL_CONFIG}" ]; then
        # shellcheck disable=SC1090
        . "${LOCAL_CONFIG}"
        info "loaded local overrides from ${LOCAL_CONFIG#"${REPO_ROOT}/"}"
    fi
    set +a

    : "${RIG_NAME:?RIG_NAME must be set}"
    : "${LAB_IP:?LAB_IP must be set}"
    : "${LAB_IFACE:?LAB_IFACE must be set}"
    : "${TFTP_ROOT:?TFTP_ROOT must be set}"
    : "${IMAGE_ROOT:?IMAGE_ROOT must be set}"
    : "${IMAGE_NAME:?IMAGE_NAME must be set}"
    : "${LAB_UID:?LAB_UID must be set}"
    : "${LAB_GID:?LAB_GID must be set}"
}

is_true() {
    case "${1,,}" in
        1|yes|true|on) return 0 ;;
        *) return 1 ;;
    esac
}

git_sha() {
    git -C "${REPO_ROOT}" rev-parse --short=12 HEAD 2>/dev/null || printf 'unknown'
}

validate_config() {
    local err=0 mac_re='^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$'
    local ip_re='^([0-9]{1,3}\.){3}[0-9]{1,3}$'

    if ! [[ "${IMAGE_NAME}" =~ ^[a-z0-9][a-z0-9._-]*$ ]]; then
        warn "IMAGE_NAME must be a safe lowercase identifier: ${IMAGE_NAME}"; err=1
    fi
    if ! [[ "${RIG_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
        warn "RIG_NAME must be lowercase kebab-case: ${RIG_NAME}"; err=1
    fi
    if ! [[ "${LAB_IP}" =~ ${ip_re} ]]; then
        warn "LAB_IP is not an IPv4 address: ${LAB_IP}"; err=1
    fi
    if ! [[ "${RIG_IP}" =~ ${ip_re} ]]; then
        warn "RIG_IP is not an IPv4 address: ${RIG_IP}"; err=1
    fi
    if [ -n "${RIG_MAC}" ] && ! [[ "${RIG_MAC}" =~ ${mac_re} ]]; then
        warn "RIG_MAC is not a MAC address: ${RIG_MAC}"; err=1
    fi
    if [ -z "${RIG_MAC}" ]; then
        warn "RIG_MAC is empty: the rig will get a dynamic lease and ${RIG_IP} stays unused"
        warn "  run 'make leases' after the first boot, then set RIG_MAC in config/rig.env"
    fi
    if ! python3 - "${LAB_IP}/${LAB_PREFIX}" "${RIG_IP}" <<'PY'
import ipaddress, sys
lab = ipaddress.ip_network(sys.argv[1], strict=False)
rig = ipaddress.ip_address(sys.argv[2])
sys.exit(0 if rig in lab and rig != lab.network_address else 1)
PY
    then
        warn "RIG_IP ${RIG_IP} is not inside ${LAB_IP}/${LAB_PREFIX} (or is the network address)"; err=1
    fi
    if [ "${LAB_IFACE}" = "$(ip -4 route show default 2>/dev/null | awk '{print $5; exit}')" ]; then
        warn "LAB_IFACE (${LAB_IFACE}) currently carries the default route; moving it to the lab subnet will cut Hauru's internet"
    fi
    return "${err}"
}

# Printable list of variables used by envsubst. Keep in sync with the .in files.
template_vars() {
    # shellcheck disable=SC2016  # literal ${VAR} placeholders consumed by envsubst
    printf '%s' '${RIG_NAME} ${RIG_ROLE} ${RIG_IP} ${RIG_MAC} ${SERVER_NAME}
${LAB_IFACE} ${LAB_IP} ${LAB_PREFIX} ${LAB_NETMASK} ${LAB_NET} ${LAB_DOMAIN}
${LAB_USER} ${LAB_UID} ${LAB_GID} ${DHCP_START} ${DHCP_END} ${DHCP_LEASE}
${IMAGE_NAME} ${DEBIAN_SUITE} ${DEBIAN_MIRROR} ${IMAGE_ARCH}
${RIG_ROOT} ${TFTP_ROOT} ${IMAGE_ROOT} ${STATE_ROOT}
${NFS_IMAGE_OPTS} ${NFS_STATE_OPTS} ${KERNEL_CONSOLE} ${TIMEZONE}
${SSH_PORT} ${BIOS_BOOTLOADER} ${RIG_RELEASE} ${RIG_VERSION}'
}

write_file() {
    # write_file <path> <mode> <<< content
    local path=$1 mode=${2:-0644}
    install -D -m "${mode}" /dev/stdin "${path}"
}

require_build_artifact() {
    [ -e "$1" ] || die "missing build artifact: $1 (run 'make render' / 'make image' first)"
}
