# Inventaire matériel — GW-B856D

> **Collecte du 2026-12-01**, en SSH depuis Hauru, sur l'image stable
> (racine NFS en lecture seule). Données brutes complètes :
> [`inventory/raw/gw-b856d-2026-12-01.txt`](../inventory/raw/gw-b856d-2026-12-01.txt).
> Données structurées : [`inventory/gw-b856d.yml`](../inventory/gw-b856d.yml).
>
> `GW-B856D` est le **nom de projet** de la machine. Le firmware ne l'expose
> pas : le DMI renvoie `Default string` / `INTEL B85` / `V5.51`. Cette carte est
> une plateforme B85 LGA1150 générique, de type carte de minage revendue sous
> plusieurs noms. **Aucun support constructeur fiable n'a été identifié.**

## 1. Synthèse

| Élément | Valeur observée | Source |
|---|---|---|
| Hôte | `gw-b856d`, `10.42.0.21/24`, MAC `20:12:21:68:00:39` | `ip`, `lspci` |
| Carte mère | `INTEL B85`, révision `V5.51`, n° `MB-202101252021` | DMI type 2 |
| Chipset | Intel B85 Express (Lynx Point) | `lspci` |
| BIOS | AMI `5.6.5`, `2021-01-25`, ROM 4 Mio, UEFI capable | DMI type 0 |
| CPU | Intel Celeron G1840, Haswell, 2 cœurs / 2 threads, 2,8 GHz | DMI, `lscpu` |
| Microcode | **0x28** (chargé tôt depuis 0x21) | `dmesg` |
| iGPU | Intel HD Graphics Haswell GT1, `8086:0402` | `lspci` |
| RAM | 8 Go DDR3-1333, 1 module sur 4, **single-channel** | DMI type 17 |
| Disque | **aucun** — pas de contrôleur SATA énuméré | `lspci`, `lsblk` |
| Réseau | Realtek RTL8168evl/8111evl, 1 Gb/s, PHY RTL8211E | `lspci`, `dmesg` |
| PCIe | 1 port CPU x16 Gen3 + PCH B85 8 lanes Gen2 | DMI, ACPI, `lspci` |
| Slots | **8 connecteurs x16 mécaniques**, topologie réelle à confirmer | constat visuel |
| USB | 2 contrôleurs EHCI USB 2.0, **pas de xHCI/USB 3.0** | `lspci` |
| Alimentation | ATX, 1 cordon, pas de BMC/IPMI ni télémétrie | DMI type 3/39 |
| Châssis | Desktop, sans verrou, état thermique `Safe` | DMI type 3 |

## 2. Identification SMBIOS

```text
System Manufacturer : Default string
System Product Name : Default string
System Version      : Default string
System Serial       : Default string
UUID                : 03000200-0400-0500-0006-000700080009
Base Board Vendor   : INTEL
Base Board Product  : B85
Base Board Version  : V5.51
Base Board Serial   : MB-202101252021
Chassis Type        : Desktop
SMBIOS              : 3.0
```

Les chaînes `Default string` confirment que le fabricant n'a pas personnalisé
le SMBIOS. Le numéro de série de la carte (`MB-202101252021`) porte la même date
que le BIOS (25/01/2021), ce qui suggère une fabrication/validation initiale à
cette date.

## 3. Processeur

| Caractéristique | Valeur |
|---|---|
| Modèle | Intel Celeron G1840 @ 2,80 GHz |
| Famille / modèle / stepping | 6 / 60 (0x3C) / 3 |
| Cœurs / threads | 2 / 2 (pas d'Hyper-Threading) |
| Fréquence | 2,8 GHz max, 800 MHz min |
| Cache | L1 2×32 Kio data + 2×32 Kio instruction, L2 2×256 Kio, L3 2 Mio |
| Socket | LGA1150 |
| Virtualisation | VT-x oui ; **VT-d non** (Celeron) |
| Jeu d'instructions | SSE4.2, pas d'AVX, **pas d'AES-NI** |
| ECC | non supporté |
| Mémoire max CPU | 32 Go |
| TDP | 53 W (fiche Intel) |
| Microcode actif | **0x28** |

Le CPU est le point faible du banc : 2 cœurs sans SMT, 2 Mio de L3, pas d'AVX.
Il suffit pour piloter le PXE/NFS, `openFPGALoader`, `yosys`/`nextpnr` sur de
petits designs, mais pas pour de la compilation FPGA lourde ou de la simulation
Verilator intensive.

## 4. Mémoire

| Caractéristique | Valeur |
|---|---|
| Total visible | 8 061 444 Kio (7,7 Gio) |
| Module installé | Kingston `SMD16D3LS1KBGR/8G`, 8 Go, DDR3-1333, 2Rx8, 1,5 V |
| Emplacement | `ChannelA-DIMM0` (BANK 0) |
| Autres emplacements | `ChannelA-DIMM1`, `ChannelB-DIMM0`, `ChannelB-DIMM1` : vides |
| Slots totaux | 4 |
| Capacité max DMI | 32 Go |
| Correction d'erreur | aucune (non-ECC) |
| Mode actuel | **single-channel** (un seul module) |
| Vitesse configurée | 1333 MT/s |

Le DMI déclare des modules **SODIMM** ; c'est cohérent avec certaines cartes de
minage compactes, mais à confirmer visuellement. Pour améliorer nettement les
performances, ajouter un second module identique (dual-channel), voire 4×8 Go
pour 32 Go. La carte ne fait pas d'ECC.

## 5. Carte mère, chipset et BIOS

- Chipset **Intel B85 Express** (Lynx Point), socket LGA1150.
- BIOS **American Megatrends (AMI) 5.6.5**, date **25/01/2021**, ROM **4 Mio**,
  BIOS révision 5.6, **UEFI supporté**, ROM **socketée** (DMI).
- Le boot actuel est **legacy/CSM + iPXE** (`undionly.kpxe`). L'UEFI n'est pas
  utilisé ; `ipxe.efi` existe côté TFTP pour un test ultérieur.
- Le DMI indique `BIOS is upgradeable`, mais **aucune image BIOS officielle
  n'a été trouvée** pour cette carte générique. Ne pas flasher un BIOS B85
  d'une autre marque.
- **Pas de BMC/IPMI**, pas de TPM, pas de contrôleur de gestion. Une coupure à
  distance ne peut passer que par une prise pilotée (`power/hook`), absente
  aujourd'hui.

### 5.1 Contrôleurs intégrés absents ou désactivés

Le `lspci` ne montre **ni contrôleur SATA** (`00:1f.2`), **ni xHCI USB 3.0**
(`00:14.0`). Seuls deux EHCI USB 2.0 sont présents. C'est probablement un choix
BIOS/carte de minage, pas une absence matérielle du PCH B85. Conséquence :

- aucun disque SATA, aucun port USB 3.0 utilisable ;
- les câbles JTAG/USB des FPGA fonctionnent en USB 2.0 ;
- pour un SSD, il faudrait vérifier le BIOS et le câblage SATA.

## 6. PCIe : topologie logique

### 6.1 Budget de lanes

| Origine | Lanes | Génération | Ports racine |
|---|---:|---|---|
| CPU Haswell (Celeron G1840) | 16 | PCIe 3.0 | `PEG0`, `PEG1`, `PEG2` (partagent les 16 lanes) |
| PCH B85 | 8 | PCIe 2.0 | `RP01` à `RP08` |

Les trois ports PEG sont des **fonctions du même contrôleur CPU** : ils ne
s'ajoutent pas aux 16 lanes. Le firmware actuel n'expose que `PEG0` en x16 ; une
bifurcation x8/x8 ou x8/x4/x4 n'est pas visible.

### 6.2 Ports racine déclarés par l'ACPI

L'ACPI décrit 3 ports PEG et 8 ports PCH, même si la plupart ne sont pas
énumérés quand les slots sont vides :

| Nom ACPI | Adresse PCI | Origine | État observé |
|---|---|---|---|
| `PEG0` | `00:01.0` | CPU | **énuméré**, x16 capable, NIC derrière |
| `PEG1` | `00:01.1` | CPU | déclaré ACPI, non énuméré |
| `PEG2` | `00:01.2` | CPU | déclaré ACPI, non énuméré |
| `RP01` | `00:1c.0` | PCH | déclaré ACPI, non énuméré |
| `RP02` | `00:1c.1` | PCH | déclaré ACPI, non énuméré |
| `RP03` | `00:1c.2` | PCH | déclaré ACPI, non énuméré |
| `RP04` | `00:1c.3` | PCH | déclaré ACPI, non énuméré ; slot J6B1 |
| `RP05` | `00:1c.4` | PCH | déclaré ACPI, non énuméré ; slot J6D1 |
| `RP06` | `00:1c.5` | PCH | déclaré ACPI, non énuméré ; slot J7B1 |
| `RP07` | `00:1c.6` | PCH | déclaré ACPI, non énuméré ; slot J8B4 |
| `RP08` | `00:1c.7` | PCH | déclaré ACPI, non énuméré |

Le DSDT ne contient **aucun `_SUN`** permettant de numéroter les slots
physiques. Il faut donc se baser sur le SMBIOS et/ou sur un test avec une carte.

### 6.3 Slots décrits par le SMBIOS

`dmidecode -t slot` ne décrit que **5 connecteurs**, alors que la carte possède
**8 slots x16 mécaniques** (constat visuel). C'est une limite du SMBIOS de cette
carte générique.

| Slot DMI | Adresse PCI | Port ACPI | Largeur DMI | Longueur | État réel |
|---|---|---|---|---|---|
| `J6B2` | `00:01.0` | `PEG0` | **x16** | Long | **NIC Realtek** (lien x1) |
| `J6B1` | `00:1c.3` | `RP04` | x1 | Short | vide / non énuméré |
| `J6D1` | `00:1c.4` | `RP05` | x1 | Short | vide / non énuméré |
| `J7B1` | `00:1c.5` | `RP06` | x1 | Short | vide / non énuméré |
| `J8B4` | `00:1c.6` | `RP07` | x1 | Short | vide / non énuméré |

> ⚠️ Le DMI marque les 5 slots `Current Usage: In Use`, mais **ce champ est
> statique et faux** : au moment de la collecte, seul le NIC derrière `PEG0` est
> réellement énuméré. Les quatre slots x1 sont vides ou leur port racine est
> désactivé par le BIOS.

### 6.4 Les 8 slots « en apparence x16 »

La topologie la plus cohérente avec le matériel est :

```text
CPU G1840 ── PEG0 00:01.0 ── x16 Gen3 ── slot J6B2 (occupé par le NIC ?)
             PEG1 00:01.1 ── non utilisé
             PEG2 00:01.2 ── non utilisé

B85 PCH ──── RP01 00:1c.0 ── x1 Gen2 ── slot supplémentaire ?
             RP02 00:1c.1 ── x1 Gen2 ── slot supplémentaire ?
             RP03 00:1c.2 ── x1 Gen2 ── slot supplémentaire ?
             RP04 00:1c.3 ── x1 Gen2 ── J6B1
             RP05 00:1c.4 ── x1 Gen2 ── J6D1
             RP06 00:1c.5 ── x1 Gen2 ── J7B1
             RP07 00:1c.6 ── x1 Gen2 ── J8B4
             RP08 00:1c.7 ── x1 Gen2 ── réserve / slot ?
```

**Interprétation** : 1 slot x16 électrique (CPU) + 7 slots x1 électriques (PCH)
= 8 slots mécaniques. Le SMBIOS n'en décrit que 5 ; les 3 autres utilisent
probablement 3 des fonctions PCH `00:1c.0`, `.1`, `.2` ou `.7`, mais **le
mapping exact n'est pas exposé par le firmware**. Il reste une fonction PCH
libre (réserve ou périphérique interne).

Conséquences pratiques :

- un connecteur x16 mécanique n'est **pas** nécessairement x16 électrique ;
- seul `J6B2`/`PEG0` peut fournir du x16 Gen3 ;
- les autres slots sont x1 Gen2 (~500 Mo/s utiles), suffisants pour du JTAG ou
  des FPGA à faible bande passante, insuffisants pour un accélérateur mémoire ;
- **aucun switch PCIe/PLX** n'est présent : tous les ports sont des ports racine
  CPU/PCH, donc pas de partage de bande passante entre slots au-delà du budget
  de lanes.

### 6.5 Le NIC occupe PEG0

Le seul périphérique PCIe énuméré est le NIC Realtek :

```text
00:01.0 PCI bridge (PEG0, x16 capable)
   └── 01:00.0 Realtek RTL8168evl/8111evl (NIC, x1)
```

Détail du lien :

```text
LnkCap: Speed 8GT/s, Width x16
LnkSta: Speed 2.5GT/s, Width x1
```

Le DMI déclare un « Onboard LAN » à `00:19.0`, mais **ce device n'existe pas**
dans `lspci`. Le NIC actif est donc :

- soit une **carte PCIe x1 Realtek** installée dans le slot x16 `J6B2` ;
- soit un NIC soudé dont le câblage passe par `PEG0` (moins probable).

**À vérifier visuellement.** Si c'est une carte x1 dans `J6B2`, elle **occupe le
seul slot x16** : pour utiliser une carte FPGA x16, il faudrait la déplacer vers
un slot PCH x1 et vérifier que le PXE démarre toujours. Si le NIC est soudé, le
slot x16 est peut-être indépendant : là encore, vérification physique requise.

### 6.6 Cartes présentes

Au moment de la collecte : **aucune carte FPGA, GPU ou accélérateur** n'est
énumérée. Seul le NIC est présent. Si des cartes sont physiquement installées
mais absentes de `lspci`, suspecter :

- alimentation auxiliaire absente (les slots de minage ont souvent des
  connecteurs Molex/PCIe dédiés) ;
- carte mal enfoncée ou riser x1 défectueux ;
- port racine désactivé par le BIOS quand le slot est vide ;
- carte en panne.

### 6.7 Procédure pour cartographier les 8 slots

Le firmware ne donne pas le mapping physique. Pour l'établir :

1. insérer **une seule** carte connue (x1 ou x4) dans un slot ;
2. démarrer, puis relever :

   ```sh
   lspci -Dnn
   lspci -PP
   sudo lspci -vv | grep -E 'LnkCap|LnkSta'
   sudo dmidecode -t slot
   ```

3. noter l'adresse PCI (`00:1c.x` ou `00:01.0`) et la largeur négociée ;
4. répéter slot par slot, en étiquetant physiquement les connecteurs.

Un slot dont le port racine reste absent après insertion est soit non câblé,
soit désactivé par le BIOS. Cette procédure est la seule fiable pour les 3 slots
non décrits par le SMBIOS.

## 7. Stockage, USB et audio

### Stockage

- **Aucun disque** : `lsblk` ne montre que `zram0` (1,9 Go de swap compressé).
- **Aucun contrôleur SATA** dans `lspci` ; le PCH B85 en possède pourtant, mais
  il est désactivé ou non routé.
- La racine est NFS (`10.42.0.1:/srv/rig/images/trixie/rootfs`) avec overlay
  tmpfs sur l'image cible ; l'état persistant est sur NFS.

### USB

- 2 contrôleurs **EHCI USB 2.0** (`00:1a.0`, `00:1d.0`) ;
- **pas de xHCI USB 3.0** ;
- hubs Intel intégrés, clavier Macally SLIMKEYC sur `2-1.4` ;
- les adaptateurs JTAG USB (FTDI, Digilent, etc.) fonctionnent en USB 2.0.

### Audio et affichage

- iGPU Intel HD Graphics Haswell GT1 (`00:02.0`, driver `i915`) ;
- audio HDMI Haswell (`00:03.0`) + audio HD PCH (`00:1b.0`) ;
- pas de GPU dédié, pas de sortie DisplayPort/HDMI documentée au-delà de
  l'iGPU.

## 8. Réseau

| Caractéristique | Valeur |
|---|---|
| Contrôleur | Realtek RTL8168evl/8111evl (`10ec:8168`, rev 07) |
| PHY | RTL8211E Gigabit Ethernet |
| Driver | `r8169` |
| Adresse MAC | `20:12:21:68:00:39` |
| Lien | 1 Gb/s, full duplex, autoneg |
| PCI | `01:00.0`, derrière `PEG0` (`00:01.0`), lien x1 2,5 GT/s |
| PXE | iPXE legacy `undionly.kpxe` |
| Firmware | pas de flash dédié ; fichiers `rtl_nic/*.fw` présents |
| EEPROM VPD | absente/invalide (`invalid VPD tag 0xff`) — optionnel |

Le NIC est le **seul moyen de boot** et le seul périphérique PCIe actif. Un lien
1 Gb/s est observé ; un câble ou un port 100 Mb/s peut faire négocier 100 Mb/s,
ce qui ralentit fortement le root NFS.

## 9. Capteurs, alimentation et châssis

### Capteurs (au repos, 2026-12-01)

```text
acpitz : 27,8 °C / 29,8 °C
coretemp package 0 : 25,0 °C (high 80, crit 100)
Core 0 : 24,0 °C
Core 1 : 25,0 °C
```

`lm-sensors` ne voit pas de ventilateur (pas de tachymètre exposé). Surveiller
les températures sous charge avec `sensors` et éventuellement `turbostat`.

### Alimentation

- Châssis Desktop, **1 cordon d'alimentation**, pas de verrou.
- Pas de BMC/IPMI, pas de capteur de puissance, pas de commande d'alimentation
  intégrée.
- Le slot PEG0 déclare une limite de **75 W** (`SltCap PowerLimit 75W`) ; les
  cartes de minage peuvent avoir des alimentations auxiliaires Molex/PCIe.
- Une prise pilotée (`power/hook`) est la seule voie de coupure à distance ;
  elle n'est pas installée.

## 10. BIOS et firmware : versions et mises à jour

### 10.1 BIOS

| Champ | Valeur |
|---|---|
| Vendor | American Megatrends Inc. |
| Version | **5.6.5** |
| Date | **2021-01-25** |
| Taille ROM | 4 Mio |
| Révision | 5.6 |
| UEFI | supporté |
| Boot actuel | Legacy/CSM + iPXE |
| Mise à jour | **aucune image officielle identifiée** |

La carte est une plateforme B85 générique revendue sous divers noms ; le DMI ne
donne ni fabricant ni modèle commercial. **Aucune page de support constructeur
n'a pu être identifiée.** Le BIOS 5.6.5 (25/01/2021) est la dernière version
connue pour cette carte ; ne pas flasher un BIOS d'une autre carte B85, même
proche : le risque de brique est élevé (VRM, Super I/O, GPIO, microcode ME).

Si un BIOS constructeur était trouvé :

1. sauvegarder la ROM SPI actuelle (lecteur externe ou `flashrom` avec
   programmateur) ;
2. vérifier le modèle exact sur la sérigraphie et la révision ;
3. flasher uniquement une image correspondant à cette révision ;
4. prévoir un retour arrière matériel (SPI de secours).

### 10.2 Intel Management Engine (ME)

```text
/sys/class/mei/mei0/fw_ver :
  0:9.1.40.1000
  0:9.1.41.3024
```

- version active : **9.1.40.1000** ;
- seconde version rapportée : **9.1.41.3024** (recovery/alternative exposée par
  le firmware) ;
- SKU **1.5 MB** ;
- **pas de mise à jour autonome** : le ME est dans l'image BIOS ; toute mise à
  jour passe par un flash BIOS complet, avec les mêmes risques.

### 10.3 Microcode CPU

| Champ | Valeur |
|---|---|
| Révision active | **0x28** |
| Révision BIOS au boot | 0x21, mise à jour tôt vers 0x28 |
| Paquet Debian | `intel-microcode 3.20260925.1~deb13u1` |
| Fichier | `/usr/lib/firmware/intel-ucode/06-3c-03.initramfs` |
| Dernière révision publique | **0x28** pour `06-3c-03` (Haswell C0) |

La révision 0x28 est la dernière publiée pour ce CPU. Le paquet Debian est à
jour ; une mise à jour ne pourrait venir que d'un nouveau paquet `intel-microcode`
ou du BIOS. Pour l'appliquer, reconstruire l'image (le microcode est chargé par
l'initramfs) puis republier.

Référence : `microcode_ctl` AlmaLinux, mise à jour `06-3c-03/0x32` de 0x27 vers
0x28 — <https://git.almalinux.org/rpms/microcode_ctl/raw/commit/c0eebc51c52465a2d79102dd63f7be9048331cf5/microcode_ctl.spec>.

### 10.4 NIC Realtek

- Pas de firmware flashable : le RTL8168evl utilise le driver `r8169` et,
  éventuellement, un fichier `rtl_nic/rtl8168g-2.fw` chargé par le noyau.
- Le fichier est présent dans `/lib/firmware/rtl_nic/`, mais aucun chargement
  externe n'apparaît dans `dmesg` pour ce modèle.
- La VPD EEPROM est absente/invalide (`invalid VPD tag 0xff`), ce qui est
  optionnel et sans impact connu.
- **Aucune mise à jour firmware** : mettre à jour le noyau/driver si besoin.

### 10.5 Synthèse des mises à jour

| Composant | Version actuelle | Mise à jour disponible | Action |
|---|---|---|---|
| BIOS AMI | 5.6.5 (2021-01-25) | non identifiée | ne pas flasher sans image constructeur validée |
| Intel ME | 9.1.40.1000 (recovery 9.1.41.3024) | via BIOS uniquement | attendre une image BIOS vérifiée |
| Microcode CPU | 0x28 | non (dernière révision) | reconstruire l'image si paquet Debian mis à jour |
| NIC Realtek | r8169 / RTL8168evl | non | driver noyau uniquement |
| iGPU Intel | i915 | non | firmware noyau |
| FPGA / accélérateurs | aucune carte détectée | — | outils constructeur, bitstreams |
| `fwupd` | absent | — | pas de capsule UEFI ; mises à jour manuelles |

## 11. Checklist BIOS

À vérifier une fois, écran et clavier branchés :

- [ ] **Boot réseau** activé pour la NIC Realtek, en **Legacy/CSM** (PXE
      `undionly.kpxe`). L'UEFI est supporté mais non utilisé.
- [ ] **Ordre de boot** : Network en premier, USB ensuite, pas de disque.
- [ ] **Secure Boot désactivé** si passage en UEFI/iPXE EFI.
- [ ] **Above 4G Decoding** activé si une carte FPGA a des BAR > 4 Go ;
      désactiver en cas d'instabilité.
- [ ] **VT-x** activé ; **VT-d absent** sur ce Celeron.
- [ ] **Restore on AC Power Loss** = Power On (utile avec prise pilotée).
- [ ] **XHCI Hand-off** sans objet : pas de xHCI.
- [ ] **SATA** : contrôleur non énuméré ; ne pas compter sur un disque.
- [ ] **Fan control** : vérifier que les ventilateurs du châssis tournent ;
      pas de tachymètre logiciel.
- [ ] **CMOS** : noter les réglages ; la pile d'une carte d'occasion peut être
      morte. Un retour aux défauts peut casser le PXE.

## 12. Limites et risques

- **Carte générique** : pas de support constructeur, pas de page BIOS fiable.
- **8 slots x16 mécaniques mais topologie réelle partielle** : un seul x16
  électrique (PEG0), les autres vraisemblablement x1 PCH ; 3 slots non décrits
  par le SMBIOS.
- **NIC sur PEG0** : si c'est une carte x1 dans le slot x16, le seul slot x16
  est occupé. Vérifier visuellement avant d'installer une carte FPGA x16.
- **RAM single-channel 8 Go** : suffisant pour le contrôle, limitant pour la
  compilation ; passer à 2×8 Go pour le dual-channel.
- **Pas de SATA ni USB 3.0** : stockage réseau uniquement, JTAG en USB 2.0.
- **Pas d'ECC, pas de VT-d, pas de TPM** : pas de passthrough PCIe vers VM,
  pas de chiffrement matériel.
- **Pas de BMC** : coupure à distance uniquement par prise pilotée.
- **Horloge du rig non fiable** : la date vue sur le nœud peut être fausse
  (pas de RTC/NTP stable) ; se fier à Hauru pour l'horodatage.

## 13. Reproductibilité

Collecte automatique :

```sh
cd ~/GitHub/equipment-rig
./scripts/collect-inventory.sh
# → inventory/raw/gw-b856d-YYYY-MM-DD.txt
```

La collecte utilise `scripts/rigctl.sh ssh` (clé `secrets/id_ed25519_rig`) et
les commandes suivantes, toutes en lecture seule :

```sh
sudo dmidecode
lscpu
free -h
lspci -t ; lspci -PP ; lspci -nn ; sudo lspci -vvvnn
lsblk -o NAME,SIZE,TYPE,FSTYPE,MODEL,SERIAL
ip -details link show ; ip -4 addr show ; ip route show
lsusb ; lsusb -t
sudo dmesg
sensors
```

Les données brutes de cette collecte sont dans
[`inventory/raw/gw-b856d-2026-12-01.txt`](../inventory/raw/gw-b856d-2026-12-01.txt).
