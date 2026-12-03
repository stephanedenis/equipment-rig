#!/usr/bin/env bash
# Turn Hauru into the PXE + NFS boot server for the lab segment.
#
#   sudo make setup            # install packages, configure NIC, firewall, services
#   sudo make setup ARGS=--dry-run
#
# Idempotent. It never touches the house-LAN NIC (enp0s25 by default); only the
# dedicated lab interface is moved to 10.42.0.1/24.
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config
validate_config || true

DRY_RUN=0
ASSUME_YES=0
while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        -y|--yes)  ASSUME_YES=1 ;;
        -h|--help)
            sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
            exit 0 ;;
        *) die "unknown option: $1" ;;
    esac
    shift
done

need_root setup
require_build_artifact "${BUILD_DIR}/pxe/dnsmasq.conf"
require_build_artifact "${BUILD_DIR}/pxe/exports"
require_build_artifact "${BUILD_DIR}/tftp/menu.ipxe"

run() {
    if [ "${DRY_RUN}" -eq 1 ]; then
        printf '  + %s\n' "$*" >&2
    else
        "$@"
    fi
}

write_root_file() {
    local path=$1 mode=$2 content=$3
    if [ "${DRY_RUN}" -eq 1 ]; then
        printf '  + write %s (%s)\n' "${path}" "${mode}"
        return 0
    fi
    install -d -m 0755 "$(dirname "${path}")"
    printf '%s\n' "${content}" > "${path}"
    chmod "${mode}" "${path}"
}

ip link show "${LAB_IFACE}" >/dev/null 2>&1 || die "lab interface not found: ${LAB_IFACE}"

UPLINK="$(ip -4 route show default | awk '{print $5; exit}')"
[ -n "${UPLINK}" ] || warn "no default route found; NAT will be skipped"
if [ -n "${UPLINK}" ] && [ "${UPLINK}" = "${LAB_IFACE}" ]; then
    die "LAB_IFACE also carries the default route; move the lab segment to a dedicated NIC first (see docs/network.md)"
fi
UPLINK_ZONE=""
if [ -n "${UPLINK}" ]; then
    UPLINK_ZONE="$(firewall-cmd --get-zone-of-interface="${UPLINK}" 2>/dev/null | head -1)"
    [ -n "${UPLINK_ZONE}" ] || UPLINK_ZONE="public"
fi

cat <<EOF

  Host setup plan
  ---------------
  lab interface : ${LAB_IFACE} -> ${LAB_IP}/${LAB_PREFIX} (no default route)
  DHCP/TFTP     : dnsmasq on ${LAB_IFACE}, pool ${DHCP_START}-${DHCP_END}
  NFS exports   : ${IMAGE_ROOT} (ro), ${STATE_ROOT} (rw) to ${LAB_NET}
  TFTP root     : ${TFTP_ROOT}
  firewall      : ${LAB_IFACE} in 'trusted' zone
  NAT           : $([ "${ENABLE_NAT}" = "1" ] && printf 'yes, %s -> %s (%s)' "${LAB_NET}" "${UPLINK}" "${UPLINK_ZONE}" || printf 'no')
  node lease    : ${RIG_MAC:-<dynamic>} -> ${RIG_IP}

EOF

if [ "${ASSUME_YES}" -ne 1 ]; then
    [ -t 0 ] || die "refusing to modify the host in a non-interactive session; re-run with --yes"
    read -r -p "Apply this plan? [y/N] " answer
    [[ "${answer}" =~ ^[yY]$ ]] || { info "aborted"; exit 1; }
fi

# ---------------------------------------------------------------------------
# 1. Packages
# ---------------------------------------------------------------------------
info "checking packages"
missing=()
for pkg in dnsmasq nfs-kernel-server ipxe-bootimgs syslinux tftp; do
    rpm -q "${pkg}" >/dev/null 2>&1 || missing+=("${pkg}")
done
if [ ${#missing[@]} -gt 0 ]; then
    info "installing: ${missing[*]}"
    run zypper --non-interactive install --no-recommends "${missing[@]}"
else
    ok "all packages present"
fi

# ---------------------------------------------------------------------------
# 2. Directories and ownership
# ---------------------------------------------------------------------------
info "creating ${RIG_ROOT}"
run install -d -m 0755 "${RIG_ROOT}" "${TFTP_ROOT}" "${IMAGE_ROOT}" "${STATE_ROOT}"
run install -d -m 0755 "${IMAGE_ROOT}/${IMAGE_NAME}" "${TFTP_ROOT}/images/${IMAGE_NAME}"
run install -d -m 0770 "${STATE_ROOT}/${RIG_NAME}"
run chown "${LAB_UID}:${LAB_GID}" "${STATE_ROOT}/${RIG_NAME}"
run install -d -m 0755 -o root -g root /var/lib/dnsmasq
if [ "${DRY_RUN}" -eq 0 ]; then
    if [ ! -f /var/lib/dnsmasq/dnsmasq.leases ]; then
        install -o root -g root -m 0644 /dev/null /var/lib/dnsmasq/dnsmasq.leases
    fi
    # root ouvre le lease file avant d'abandonner ses privilèges ; s'il
    # appartient à dnsmasq, root a besoin de CAP_DAC_OVERRIDE, que la
    # politique SELinux dnsmasq_t refuse. Le fichier doit rester root:root.
    chown root:root /var/lib/dnsmasq /var/lib/dnsmasq/dnsmasq.leases
    chmod 0755 /var/lib/dnsmasq
    chmod 0644 /var/lib/dnsmasq/dnsmasq.leases
fi
# SELinux : un dossier créé par `install -d` reste en var_lib_t, ce qui empêche
# dnsmasq d'y écrire son lease file. Le type attendu par la politique est
# dnsmasq_lease_t (voir /etc/selinux/targeted/contexts/files/file_contexts).
if command -v chcon >/dev/null 2>&1; then
    run chcon -t dnsmasq_lease_t /var/lib/dnsmasq 2>/dev/null || true
    if [ -f /var/lib/dnsmasq/dnsmasq.leases ]; then
        run chcon -t dnsmasq_lease_t /var/lib/dnsmasq/dnsmasq.leases 2>/dev/null || true
    fi
fi

# ---------------------------------------------------------------------------
# 3. Dedicated lab interface (NetworkManager, then iproute2 fallback)
# ---------------------------------------------------------------------------
info "configuring ${LAB_IFACE} as ${LAB_IP}/${LAB_PREFIX}"
if command -v nmcli >/dev/null 2>&1 && systemctl is-active --quiet NetworkManager; then
    if grep -qx 'rig-lab' < <(nmcli -t -f NAME connection show); then
        run nmcli connection modify rig-lab \
            connection.interface-name "${LAB_IFACE}" \
            ipv4.method manual \
            ipv4.addresses "${LAB_IP}/${LAB_PREFIX}" \
            ipv4.never-default yes \
            ipv4.ignore-auto-dns yes \
            ipv6.method disabled \
            connection.autoconnect yes
    else
        run nmcli connection add type ethernet con-name rig-lab ifname "${LAB_IFACE}" \
            ipv4.method manual \
            ipv4.addresses "${LAB_IP}/${LAB_PREFIX}" \
            ipv4.never-default yes \
            ipv4.ignore-auto-dns yes \
            ipv6.method disabled \
            connection.autoconnect yes
    fi

    # Stop the old DHCP profile from grabbing the interface again.
    current="$(nmcli -g GENERAL.CONNECTION device show "${LAB_IFACE}" 2>/dev/null | head -1 || true)"
    if [ -n "${current}" ] && [ "${current}" != "rig-lab" ] && [ "${current}" != "--" ]; then
        run nmcli connection modify "${current}" connection.autoconnect no
        info "disabled autoconnect on previous profile: ${current}"
    fi
    run nmcli connection up rig-lab
else
    warn "NetworkManager not active; using volatile iproute2 configuration"
    run ip link set "${LAB_IFACE}" up
    run ip address replace "${LAB_IP}/${LAB_PREFIX}" dev "${LAB_IFACE}"
fi

if [ "${DRY_RUN}" -eq 0 ]; then
    grep -q "${LAB_IP}/" < <(ip -4 -brief address show dev "${LAB_IFACE}" 2>/dev/null) \
        || die "${LAB_IFACE} did not get ${LAB_IP}; check 'nmcli device status'"
fi

# ---------------------------------------------------------------------------
# 4. Routing and sysctl
# ---------------------------------------------------------------------------
info "configuring sysctl"
sysctl_content="# Managed by equipment-rig."
if [ "${ENABLE_NAT}" = "1" ]; then
    sysctl_content+=$'\nnet.ipv4.ip_forward=1'
fi
if [ "${ENABLE_IPV6_LAB}" != "1" ]; then
    sysctl_content+=$'\nnet.ipv6.conf.'"${LAB_IFACE}"'.disable_ipv6=1'
fi
write_root_file /etc/sysctl.d/90-rig-lab.conf 0644 "${sysctl_content}"
run sysctl --system >/dev/null

# ---------------------------------------------------------------------------
# 5. firewalld: lab iface trusted, NAT for the lab subnet
# ---------------------------------------------------------------------------
info "configuring firewalld"
run firewall-cmd --permanent --zone=trusted --change-interface="${LAB_IFACE}"

if [ "${ENABLE_NAT}" = "1" ] && [ -n "${UPLINK}" ]; then
    run firewall-cmd --permanent --zone="${UPLINK_ZONE}" --add-masquerade
    if firewall-cmd --permanent --get-policies >/dev/null 2>&1; then
        if ! grep -qx 'rig-lab-forward' < <(firewall-cmd --permanent --get-policies 2>/dev/null); then
            run firewall-cmd --permanent --new-policy=rig-lab-forward
        fi
        run firewall-cmd --permanent --policy=rig-lab-forward --set-target=ACCEPT
        if ! firewall-cmd --permanent --policy=rig-lab-forward --query-ingress-zone=trusted >/dev/null 2>&1; then
            run firewall-cmd --permanent --policy=rig-lab-forward --add-ingress-zone=trusted
        fi
        if ! firewall-cmd --permanent --policy=rig-lab-forward --query-egress-zone="${UPLINK_ZONE}" >/dev/null 2>&1; then
            run firewall-cmd --permanent --policy=rig-lab-forward --add-egress-zone="${UPLINK_ZONE}"
        fi
    else
        warn "firewalld has no policy support; forwarding may need manual rules"
    fi
elif [ "${ENABLE_NAT}" != "1" ]; then
    # ENABLE_NAT=0: remove what a previous run may have installed.
    if [ -n "${UPLINK}" ] && firewall-cmd --permanent --zone="${UPLINK_ZONE}" --query-masquerade >/dev/null 2>&1; then
        run firewall-cmd --permanent --zone="${UPLINK_ZONE}" --remove-masquerade
    fi
    if firewall-cmd --permanent --get-policies >/dev/null 2>&1 \
       && grep -qx 'rig-lab-forward' < <(firewall-cmd --permanent --get-policies 2>/dev/null); then
        run firewall-cmd --permanent --delete-policy=rig-lab-forward
    fi
fi
# firewalld 2.5.2 (openSUSE) refuse de recharger ses politiques par défaut :
# « Policy 'gateway-dmz-to-HOST': name has 19 chars, max is 18 ». Les règles
# permanentes sont déjà écrites et la zone runtime de l'interface lab est
# appliquée ; on continue sans reload plutôt que d'abandonner tout le setup.
if ! run firewall-cmd --reload; then
    warn "firewall-cmd --reload a échoué (bug firewalld 2.5.2 sur les noms de politiques) ; poursuite sans reload"
fi

# ---------------------------------------------------------------------------
# 6. dnsmasq + NFS exports
# ---------------------------------------------------------------------------
info "installing dnsmasq and NFS configuration"
run install -m 0644 "${BUILD_DIR}/pxe/dnsmasq.conf" /etc/dnsmasq.d/rig.conf
run install -m 0644 "${BUILD_DIR}/pxe/exports" /etc/exports.d/rig.exports

if [ "${DRY_RUN}" -eq 0 ]; then
    dnsmasq --test || die "dnsmasq rejected /etc/dnsmasq.d/rig.conf"
fi

run systemctl enable dnsmasq >/dev/null
run systemctl restart dnsmasq
run systemctl enable nfs-server >/dev/null
run systemctl restart nfs-server
run exportfs -ra

if [ "${DRY_RUN}" -eq 0 ]; then
    systemctl is-active --quiet dnsmasq || { systemctl status --no-pager dnsmasq || true; die "dnsmasq failed to start"; }
    systemctl is-active --quiet nfs-server || { systemctl status --no-pager nfs-server || true; die "nfs-server failed to start"; }
fi

# ---------------------------------------------------------------------------
# 7. Bootloaders and menu
# ---------------------------------------------------------------------------
info "installing bootloaders in ${TFTP_ROOT}"
run install -m 0644 "${BUILD_DIR}/tftp/menu.ipxe" "${TFTP_ROOT}/menu.ipxe"
run install -d -m 0755 "${TFTP_ROOT}/pxelinux.cfg"
run install -m 0644 "${BUILD_DIR}/tftp/pxelinux.cfg/default" "${TFTP_ROOT}/pxelinux.cfg/default"

run install -m 0644 /usr/share/syslinux/pxelinux.0 "${TFTP_ROOT}/pxelinux.0"
for module in ldlinux.c32 libutil.c32 menu.c32 vesamenu.c32; do
    if [ -f "/usr/share/syslinux/${module}" ]; then
        run install -m 0644 "/usr/share/syslinux/${module}" "${TFTP_ROOT}/${module}"
    fi
done

find_ipxe() {
    find /usr/share/ipxe -maxdepth 2 -type f -name "$1" -print -quit 2>/dev/null || true
}

UNDIONLY="$(find_ipxe undionly.kpxe)"
IPXE_EFI="$(find_ipxe ipxe.efi)"
[ -n "${IPXE_EFI}" ] || IPXE_EFI="$(find_ipxe ipxe-x86_64.efi)"
[ -n "${IPXE_EFI}" ] || IPXE_EFI="$(find_ipxe snponly.efi)"

if [ -n "${UNDIONLY}" ]; then
    run install -m 0644 "${UNDIONLY}" "${TFTP_ROOT}/undionly.kpxe"
else
    warn "undionly.kpxe not found; install ipxe-bootimgs or set BIOS_BOOTLOADER=pxelinux.0"
fi
if [ -n "${IPXE_EFI}" ]; then
    run install -m 0644 "${IPXE_EFI}" "${TFTP_ROOT}/ipxe.efi"
else
    warn "no UEFI iPXE binary found; legacy BIOS boot still works"
fi

if [ "${DRY_RUN}" -eq 0 ]; then
    find "${TFTP_ROOT}" -type d -exec chmod 0755 {} +
    find "${TFTP_ROOT}" -type f -exec chmod 0644 {} +
    # dnsmasq_t ne peut pas lire le type générique var_t : le root TFTP doit
    # être étiqueté tftpdir_t (la politique SELinux l'autorise en lecture).
    if command -v chcon >/dev/null 2>&1; then
        chcon -R -t tftpdir_t "${TFTP_ROOT}" 2>/dev/null || true
    fi
fi

if [ ! -f "${TFTP_ROOT}/images/${IMAGE_NAME}/vmlinuz" ]; then
    warn "no kernel in ${TFTP_ROOT}/images/${IMAGE_NAME}; run 'sudo make publish'"
fi

# ---------------------------------------------------------------------------
# 8. Report
# ---------------------------------------------------------------------------
info "verification"
if [ "${DRY_RUN}" -eq 0 ]; then
    printf '\n  addresses\n'; ip -4 -brief address show dev "${LAB_IFACE}" | sed 's/^/    /'
    printf '\n  listeners\n'; ss -lun 2>/dev/null | grep -E "(${LAB_IP}:69|${LAB_IP}:67)" | sed 's/^/    /' || true
    printf '\n  exports\n'; exportfs -v 2>/dev/null | sed 's/^/    /' || true
    printf '\n  firewall (%s)\n' trusted; firewall-cmd --zone=trusted --list-all 2>/dev/null | sed 's/^/    /' || true
    printf '\n  ip_forward: %s\n' "$(sysctl -n net.ipv4.ip_forward 2>/dev/null)"
    printf '\n'
fi

ok "Hauru is configured as the lab boot server"
printf '    next: sudo make publish   (install %s)\n' "${IMAGE_NAME}"
printf '          make leases         (find the rig MAC)\n'
printf '          boot the rig with network/PXE enabled\n'
