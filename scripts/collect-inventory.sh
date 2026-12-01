#!/usr/bin/env bash
# collect-inventory.sh — capture l'inventaire matériel du rig en SSH.
#
# But : produire une trace datée, en lecture seule, de l'état matériel réel
#       (DMI, PCIe, CPU, RAM, réseau, USB, firmware, capteurs).
# Effets de bord : écrit inventory/raw/<RIG_NAME>-<date>.txt (aucun root local).
# Garde-fou : nécessite la clé SSH du rig ; aucune modification sur le rig.
#
# Usage :
#   ./scripts/collect-inventory.sh
#   ./scripts/collect-inventory.sh --stdout   # sans écrire de fichier
set -euo pipefail

# shellcheck source=lib/common.sh
. "$(dirname "$0")/lib/common.sh"
load_config

KEY="${REPO_ROOT}/secrets/id_ed25519_rig"
[ -r "${KEY}" ] || die "clé SSH absente : ${KEY} (lancer 'make keys' ou restaurer la clé)"

install -d -m 0755 "${REPO_ROOT}/inventory/raw"
STAMP="$(date +%F)"
OUT="${REPO_ROOT}/inventory/raw/${RIG_NAME}-${STAMP}.txt"
if [ "${1:-}" = "--stdout" ]; then
    OUT="/dev/stdout"
fi

{
    printf '# Inventaire matériel %s — collecte %s\n' "${RIG_NAME}" "$(date -Is)"
    printf '# Source : %s via scripts/rigctl.sh ssh\n' "${RIG_IP}"
    printf "# Horloge du rig potentiellement fausse ; l'horodatage ci-dessus fait foi.\n"
    "${REPO_ROOT}/scripts/rigctl.sh" ssh "$(cat <<'REMOTE'
set +e
echo '########## HOST ##########'
hostname
date -Is
cat /proc/uptime
cat /proc/cmdline

echo '########## DMI ALL ##########'
sudo dmidecode 2>&1

echo '########## LSPCI TREE ##########'
lspci -t 2>&1
echo '########## LSPCI PP ##########'
lspci -PP 2>&1
echo '########## LSPCI NN ##########'
lspci -nn 2>&1
echo '########## LSPCI VVV ##########'
sudo lspci -vvvnn 2>&1

echo '########## LSPCI SLOTS SYSFS ##########'
ls -la /sys/bus/pci/slots 2>&1
for d in /sys/bus/pci/slots/*; do
    [ -e "$d" ] || continue
    echo "--- $d"
    for f in address cur_bus_speed max_bus_speed module power; do
        [ -r "$d/$f" ] && echo "$f=$(cat "$d/$f" 2>/dev/null)"
    done
done

echo '########## CPU ##########'
lscpu 2>&1
echo '--- lscpu -e ---'
lscpu -e 2>&1
echo '--- cpuinfo key ---'
grep -E '^(processor|model name|microcode|cpu MHz|flags)' /proc/cpuinfo | head -20

echo '########## MEMORY ##########'
free -h 2>&1
echo '--- meminfo ---'
grep -E '^(MemTotal|MemFree|MemAvailable|SwapTotal|SwapFree|HugePages)' /proc/meminfo

echo '########## BLOCK ##########'
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,MODEL,SERIAL 2>&1
cat /proc/mdstat 2>&1

echo '########## NETWORK ##########'
ip -details link show 2>&1
ip -4 addr show 2>&1
ip route show 2>&1
for i in /sys/class/net/*; do
    n=${i##*/}
    echo "--- $n"
    for f in address carrier speed duplex mtu operstate; do
        [ -r "$i/$f" ] && echo "$f=$(cat "$i/$f" 2>/dev/null)"
    done
    [ -r "$i/device/uevent" ] && cat "$i/device/uevent"
done

echo '########## USB ##########'
lsusb 2>&1
lsusb -t 2>&1

echo '########## FIRMWARE ##########'
dpkg-query -W intel-microcode 2>&1
ls -l /usr/lib/firmware/intel-ucode/06-3c-03.initramfs 2>&1
ls -l /sys/class/mei/mei0/fw_ver 2>&1
[ -r /sys/class/mei/mei0/fw_ver ] && cat /sys/class/mei/mei0/fw_ver
command -v fwupdmgr || echo NO_FWUPDMGR

echo '########## DMESG KEY ##########'
sudo dmesg 2>&1 | grep -iE 'bios|dmi|microcode|pcie|pci |link|r8169|ahci|i915|usb|xhci|ehci|sata|thermal|power|error|fail' | tail -200

echo '########## SENSORS ##########'
command -v sensors >/dev/null && sensors 2>&1 || echo NO_SENSORS

echo '########## DONE ##########'
REMOTE
)"
} > "${OUT}"

if [ "${OUT}" != "/dev/stdout" ]; then
    ok "inventaire écrit : ${OUT#"${REPO_ROOT}"/}"
    printf '  taille : %s\n' "$(du -h "${OUT}" | cut -f1)"
fi
