# Inventaires matériels

- [`gw-b856d.yml`](gw-b856d.yml) — inventaire structuré du nœud GW-B856D
  (DMI, CPU, RAM, PCIe, firmware, limites).
- [`raw/gw-b856d-2026-12-01.txt`](raw/gw-b856d-2026-12-01.txt) — collecte
  brute du 2026-12-01 : `dmidecode`, `lspci -vvvnn`, CPU, mémoire, réseau,
  USB, microcode/ME, capteurs.

Régénérer une collecte :

```sh
cd ~/GitHub/equipment-rig
./scripts/collect-inventory.sh
# → inventory/raw/gw-b856d-<date>.txt
```

La collecte est **en lecture seule** sur le rig. Les valeurs de la fiche
`docs/hardware.md` priment sur les champs `Default string` du DMI, qui ne sont
pas renseignés par le fabricant.
