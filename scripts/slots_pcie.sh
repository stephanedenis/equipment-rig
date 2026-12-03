#!/usr/bin/env bash
# =============================================================================
# slots_pcie.sh — inventaire des slots PCIe du rig et largeur de lien NÉGOCIÉE.
#
# POURQUOI. La carte FPGA a 2 Hard IP x8 ; le slot peut n'offrir qu'x1, x4 ou rien
# (riser). Le LTSSM négocie la largeur, mais il faut savoir ce que le slot donne :
# ce script lit le DMI (type/largeur des slots), les root ports (présents/absents),
# et le LnkCap/LnkSta de chaque pont (la largeur réellement formée).
#
# USAGE.  make slots [ARGS=--json]          (depuis Hauru, via SSH)
#         bash scripts/slots_pcie.sh [--json] (sur le rig)
#
# LECTURES. dmidecode -t slot (sudo) ; lspci -vv (LnkCap/LnkSta) ; lspci -t (arbre) ;
#           les root ports 00:1c.* (PCH) et 00:01.0 (PEG CPU).
# CE QU'IL NE FAIT PAS. Il ne change rien (pas de setpci, pas de rescan).
# =============================================================================
set -euo pipefail
JSON=0; [ "${1:-}" = "--json" ] && JSON=1

dmi=$(sudo -n dmidecode -t slot 2>/dev/null || true)
declare -a SLOTS
while IFS= read -r line; do
  case "$line" in
    *"Designation:"*) d=${line#*Designation: }; d=${d# } ;;
    *"Type:"*) [[ ${line#*Type: } == *PCI\ Express* ]] && type="PCIe" || type="autre" ;;
    *"Current Usage:"*) usage=${line#*Current Usage: } ;;
    *"Bus Address:"*) addr=${line#*Bus Address: }; SLOTS+=("$d|$type|$usage|$addr"); unset d type usage addr ;;
  esac
done <<< "$dmi"

# largeur négociée sur chaque pont PCIe (LnkCap = max du slot, LnkSta = formé)
lien() {
  local b="$1" cap sta out
  out=$(sudo -n lspci -vv -s "$b" 2>/dev/null || true)
  cap=$(printf '%s\n' "$out" | sed -n 's/.*LnkCap:.*Width \([^,]*\).*/\1/p')
  sta=$(printf '%s\n' "$out" | sed -n 's/.*LnkSta:.*Width \([^,]*\).*/\1/p')
  echo "${cap:-?}/${sta:-?}"
}
rp=$(lspci -Dnn 2>/dev/null | grep -cE "00:1c\.[0-9]+.*PCI bridge" || true)
peg=$(lien 00:01.0)

if [ "$JSON" = 1 ]; then
  printf '{"slots":['
  first=1
  for s in "${SLOTS[@]:-}"; do
    IFS='|' read -r d t u a <<< "$s"
    [ $first = 1 ] || printf ','; first=0
    printf '{"designation":"%s","type":"%s","usage":"%s","bus":"%s","lien":"%s"}' \
      "$d" "$t" "$u" "$a" "$(lien "$a")"
  done
  printf '],"root_ports_pch":%d,"peg_j6b2":"%s"}\n' "$rp" "$peg"
else
  echo "== slots DMI =="
  for s in "${SLOTS[@]:-}"; do
    IFS='|' read -r d t u a <<< "$s"
    printf '  %-6s %-6s %-8s %-14s lien %s\n' "$d" "$t" "$u" "$a" "$(lien "$a")"
  done
  echo "== root ports PCH (00:1c.*) : $rp présents =="
  [ "$rp" -eq 0 ] && echo "  !! aucun root port PCH : les slots x1 sont DÉSACTIVÉS (BIOS) — les cartes n'y seront pas vues"
  echo "== PEG J6B2 (00:01.0) : LnkCap/LnkSta = $peg =="
  echo "   (x16 max ; si la NIC y est, la carte FPGA ne peut pas y être)"
fi
