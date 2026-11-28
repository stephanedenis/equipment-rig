# Matériel — GW-B856D

## Fiche

| Élément | Valeur | Confirmé par |
|---|---|---|
| Carte mère | GW-B856D, chipset Intel B85, socket LGA1150 | à vérifier au premier boot |
| Format | ATX, orientée minage (slots PCIe alimentés, souvent 6+) | visuel |
| CPU | Intel Celeron G1840, Haswell, 2 cœurs / 2 threads, 2,8 GHz, 2 Mo L3 | `lscpu` |
| iGPU | Intel HD Graphics (Haswell GT1) | `lspci` |
| RAM | 8 Go DDR3 (2 slots, dual channel) | `dmidecode -t memory` |
| Disque | aucun | —
| NIC | Realtek RTL8111/8168 (PXE) — le modèle exact reste à confirmer | `lspci -nn` |
| PCIe | 1×16 (CPU, Gen3) + slots x1/x16 (PCH, Gen2) selon révision | `lspci -vv` |
| Alimentation | ATX 24 broches + 4/8 broches CPU ; double PSU possible | visuel |
| Contrôle | pas d'IPMI, pas de BMC ; WoL optionnel | —
| USB | ports arrière + header interne (JTAG, série) | `lsusb` |

**Hypothèses à confirmer** : le nom commercial `GW-B856D` ne correspond pas à
une fiche publique stable. Les valeurs ci-dessus décrivent la plateforme B85
attendue ; `make ssh` puis `rig-info` donnent la vérité terrain. Si un détail
diffère (NIC, nombre de slots, chipset), mettre à jour ce document.

## Checklist BIOS

À faire une fois, écran branché et clavier USB :

- [ ] **Boot réseau activé** pour la NIC intégrée (Realtek PXE option ROM).
- [ ] **Ordre de boot** : `Network` en premier, puis USB (secours), puis
      désactiver le disque s'il y en a un.
- [ ] **Mode de boot** : `Legacy/CSM` en priorité. Passer en UEFI seulement si
      le PXE legacy ne fonctionne pas ; dans ce cas **désactiver Secure Boot**
      (iPXE n'est pas signé).
- [ ] **Above 4G Decoding** : activé si une carte PCIe a des BAR > 4 Go
      (accélérateurs, grosses FPGA). À désactiver en cas d'instabilité.
- [ ] **VT-x** : activé (utile pour des tests virtualisés légers).
- [ ] **VT-d / IOMMU** : absent sur ce Celeron ; ne pas compter sur le
      passthrough PCIe.
- [ ] **Restore on AC Power Loss** : `Power On` (le rig redémarre après une
      coupure, utile avec une prise pilotée).
- [ ] **XHCI Hand-off** : activé (les câbles JTAG USB sont reconnus par Linux).
- [ ] **CSM / Storage OpROM** : inchangé ; pas de disque à initialiser.
- [ ] **Fan control** : vérifier que les ventilateurs du châssis minage tournent
      à plein régime ou sont régulés ; une carte de minage n'a pas toujours de
      régulation.
- [ ] **CMOS** : noter les réglages ; la pile CMOS d'un rig d'occasion est
      souvent morte. Un retour aux défauts USB-first peut empêcher le PXE.

Après modification : sauvegarder le profil BIOS si la carte le permet.

## PCIe : ce qu'on peut attendre

- Le slot x16 relié au CPU est en **PCIe 3.0 x16** (Haswell).
- Les slots supplémentaires passent par le **PCH B85**, en **PCIe 2.0**, souvent
  câblés en x1 même avec un connecteur x16. C'est normal sur une carte de
  minage.
- Pas de bifurcation x8/x4/x4 sur cette plateforme.
- Une carte x16 dans un slot x1 fonctionne en x1 : bande passante ~500 Mo/s
  (Gen2 x1 = 5 GT/s). Pour du FPGA, c'est souvent suffisant ; pour un
  accélérateur mémoire, non.

Commandes utiles sur le nœud :

```sh
lspci -Dnn
sudo lspci -vv | grep -E 'LnkCap|LnkSta'   # largeur et vitesse négociées
sudo dmidecode -t slot                     # slots physiques
```

## Alimentation et intégrité

- Un châssis de minage utilise souvent **deux alimentations** reliées par un
  adaptateur Add2PSU. Vérifier que la masse est commune et que la PSU qui
  alimente la carte mère démarre en premier.
- Les risers x1 USB sont une source classique d'instabilité : tester une carte
  à la fois, puis ajouter les autres.
- Surveiller les températures :

```sh
sensors
sudo turbostat --quiet --show Package,Core,Busy_MHz,PkgWatt
```

- `stress-ng` et `memtester` sont dans l'image pour valider une configuration
  après ajout de RAM ou de carte :

```sh
stress-ng --cpu 2 --vm 1 --vm-bytes 512M --timeout 60s
memtester 1G 1
```

## Ce que le nœud n'a pas

- Pas de disque : ne pas compter sur `/var`, `/home` ou un swap sur disque.
- Pas de batterie RTC fiable : l'heure peut être fausse au boot ; NTP via NAT.
- Pas de BMC : la seule coupure propre à distance est la prise pilotée.
- Pas de VT-d : le passthrough PCIe vers une VM n'est pas supporté. Les cartes
  sont utilisées par l'hôte.
- Pas de TPM : pas de chiffrement de disque (il n'y a pas de disque).

## Vérification après installation

```sh
rig-info
lscpu
free -h
lspci -Dnn
ip -brief addr
findmnt / /var/lib/rig
zramctl
```

Consigner le résultat dans une note de lab (ou dans
`/var/lib/rig/artifacts/hardware-$(date +%F).txt`) pour suivre les changements
matériels.
