# BIOS du rig — configuration PCIe pour le projet Drave

> **But.** Exposer les slots PCIe utiles (les 4 × x1 du PCH), préparer le x8/x8x8 du PEG et le BAR0 des cartes — **sans perdre la NIC** (le seul lien SSH du rig).
>
> **Règle de ce document.** Les faits « mesurés » sont datés et reproductibles ; les **maquettes d'écran** et les **noms de menus** sont des hypothèses (BIOS AMI Aptio de carte minière) à **confirmer à l'écran**. On ne note « fait » que ce qui a été lu.

## 1. État mesuré (2026-12-03)

| Élément | Valeur mesurée | Commande |
|---|---|---|
| BIOS | **5.6.5**, 2021-01-25 | `dmidecode -t bios` |
| Slots DMI | **5** : `J6B2` (PEG `00:01.0`) + `J6B1` (`00:1c.3`), `J6D1` (`00:1c.4`), `J7B1` (`00:1c.5`), `J8B4` (`00:1c.6`) | `dmidecode -t slot` |
| Connecteurs physiques | **8 × x16** (relevé utilisateur) — 3 n'ont ni DMI ni upstream mesuré | — |
| Arbre PCIe | **11 devices** ; `00:01.0` → bus 01 → NIC Realtek `01:00.0` | `lspci -Dnn` / `lspci -t` |
| Root ports PCH | **absents** (`00:1c.*` inexistants dans l'espace de config) | `lspci -Dnn \| grep -c 00:1c` = 0 |
| NIC | Realtek `10ec:8168` sur le **PEG** (`01:00.0`) | `lspci` |
| JTAG | 4 FT232H sur le hub (ports `2-1.3.1..4`), IDCODE `0x029070dd` ×4 | `openocd` |
| Carte 1 | design **2-HIP + Signal Tap** programmé en **SRAM** (volatile) | SVF + OpenOCD, 42,5 s |

**Conséquence.** Une carte mère à 8 connecteurs physiques ne donne pas 8 ports logiques : le B85 expose 8 voies PCIe 2.0 au PCH + 16 voies CPU. Ici le BIOS ne rend visible **que le PEG** ; les 4 root ports PCH sont **désactivés/masqués**, donc les 4 slots x1 sont invisibles, même avec une carte parfaitement programmée.

## 2. Les réglages à considérer

| # | Réglage | Où (typique) | Valeur cible | Pourquoi | Si absent/refusé |
|---|---|---|---|---|---|
| 1 | **Root ports PCH / slots x1** | `Chipset → PCH-IO → PCI Express Configuration` (ou `Advanced → PCIe Configuration`) | **Enabled** pour les ports 3, 4, 5, 6 | Expose les 4 slots x1 où sont les cartes | Chercher « PCIe x1 slots », « PCIe Root Ports », « PCH PCIe » ; sinon le PEG reste le seul slot |
| 2 | **Above 4G Decoding** | `Advanced → PCI Subsystem Settings` | **Enabled** | MMIO au-delà de 4 Gio ; nécessaire si le BAR0 est grand | Le design garde un BAR0 ≤ 64 Kio |
| 3 | **PCIe Bifurcation** (PEG) | `Advanced → PCIe Configuration` / `PCI Subsystem Settings` | **x8x8** si proposé ; sinon **Auto/x16** | Les 2 Hard IP de la carte sur le PEG x16 → 2 liens x8 | Sans bifurcation : x8 seulement (le 2ᵉ HIP down), pas de x8x8 |
| 4 | **PCIe Speed** (PEG et PCH) | même page | **Auto / Gen2** | Le B85 est Gen2 ; le HIP de la carte aussi | Gen1 en cas d'instabilité |
| 5 | **CSM / Legacy** | `Boot` | **Enabled/Auto** | Le POST scanne les option ROM (la carte n'en a pas) | — |
| 6 | **IOMMU / VT-d** | `Advanced` | **Disabled** (ou Enabled si le DMA en a besoin) | DMA plus simple sans IOMMU ; à activer si le driver l'exige | — |
| 7 | **PCIe Hot Plug** | `Chipset` | **Disabled** | Pas de hot-plug fiable sur ce rig | — |
| 8 | **Restore on AC Power Loss** | `Chipset` | **Power On** (ou Last State) | Éviter un rig éteint après une coupure | — |
| 9 | **Watchdog / POST delay** | `Chipset` / `Boot` | POST delay 3–5 s si proposé | Laisser le temps de voir/capturer le POST | — |

## 3. Maquettes d'écran (à confirmer)

> Les libellés exacts varient ; la **structure** est celle d'un Aptio de carte minière. Chercher les mots-clés en gras.

```
┌──────────────────────────────────────────────────────────────┐
│  Advanced                                                    │
│                                                              │
│   > PCI Subsystem Settings        ← Above 4G, bifurcation    │
│   > PCIe Configuration            ← page dédiée (minière)    │
│   > PCH-IO Configuration          ← root ports PCH           │
│   > SATA Configuration                                       │
│   > USB Configuration                                        │
│                                                              │
│  ←→ Select Screen   ↑↓ Select Item   Enter Go   F10 Save     │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│  Advanced → PCI Subsystem Settings                           │
│                                                              │
│   Above 4G Decoding ............ [Enabled]  ← réglage 2      │
│   SR-IOV Support ............... [Disabled]                  │
│   PCIe Bifurcation ............. [x8x8]     ← réglage 3      │
│   PCIe Speed ................... [Auto]     ← réglage 4      │
│                                                              │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│  Chipset → PCH-IO Configuration → PCI Express Configuration  │
│                                                              │
│   PCIe Root Port 1 (00:1c.0) ... [Enabled]                   │
│   PCIe Root Port 2 (00:1c.1) ... [Enabled]                   │
│   PCIe Root Port 3 (00:1c.2) ... [Enabled]                   │
│   PCIe Root Port 4 (00:1c.3) ... [Enabled]  ← J6B1           │
│   PCIe Root Port 5 (00:1c.4) ... [Enabled]  ← J6D1           │
│   PCIe Root Port 6 (00:1c.5) ... [Enabled]  ← J7B1           │
│   PCIe Root Port 7 (00:1c.6) ... [Enabled]  ← J8B4           │
│   PCIe Root Port 8 (00:1c.7) ... [Enabled]                   │
│                                                              │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│  Save & Exit                                                 │
│                                                              │
│   Save Changes and Exit ......... [Enter]  ← F10             │
│   Discard Changes and Exit ...... [Enter]                    │
│   Restore Defaults .............. [Enter]  ← rollback        │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

## 4. Procédure (checklist)

**Avant.**
1. Relever l'état : `lspci -Dnn > /tmp/lspci-avant.txt` ; `dmidecode -t slot > /tmp/slots-avant.txt`.
2. Vérifier que la **flash** de la carte 1 porte bien `safe_idle` (aucun endpoint PCIe au boot) : le POST ne peut pas être bloqué par la carte. Le design 2-HIP est en **SRAM** et sera perdu à la coupure — normal.
3. Noter les valeurs actuelles des réglages 1–9 (photo/maquette annotée).

**Pendant.**
4. Entrer au BIOS : **Del** (ou **F2**) au POST ; si l'écran est trop rapide, redémarrer et marteler la touche.
5. Appliquer les réglages 1, 2, 4 (et 3 si bifurcation proposée) ; laisser 5–9 par défaut au premier essai.
6. **Sauver** (F10) → redémarrer.

**Après.**
7. `lspci -Dnn | grep -c 00:1c` doit être **> 0** (les root ports apparaissent).
8. `dmidecode -t slot` : vérifier la cohérence.
9. Programmer la carte 1 en SRAM (SVF + OpenOCD, cf. [`stratix-pcie.md`](stratix-pcie.md) et [`../../FPGA-Stratix-V/docs/toolchain.md`](../../FPGA-Stratix-V/docs/toolchain.md) §4) puis `echo 1 > /sys/bus/pci/rescan` ; `lspci -Dnn | grep -i 1414` doit montrer l'endpoint.
10. Lire le **LnkSta** : `lspci -vv -s <bus>:00.0 | grep -E "LnkCap|LnkSta"` → largeur **x1** dans un slot x1, **x8** dans le PEG.

**Rollback.** `Restore Defaults` (ou remettre les valeurs notées) ; si le POST bloque après un changement, couper l'alimentation, retirer la carte du slot concerné, redémarrer, puis rétablir.

## 5. Vérification (commandes)

```bash
# sur le rig
sudo -n dmidecode -t bios | grep -E "Version|Release Date"
sudo -n dmidecode -t slot | grep -E "Designation|Bus Address"
lspci -Dnn | grep -c "00:1c\."          # attendu > 0 après réglage
lspci -Dnn | grep -iE "1414|altera"     # l'endpoint de la carte
sudo -n sh -c 'echo 1 > /sys/bus/pci/rescan'
lspci -vv -s <bus>:00.0 | grep -E "LnkCap|LnkSta"
```

## 6. Risques et parades

| Risque | Pourquoi | Parade |
|---|---|---|
| **Perdre la NIC** | Elle est sur le PEG (`01:00.0`) ; c'est le seul lien réseau | Ne jamais désactiver le PEG/x16 ; ne pas déplacer la NIC sans avoir les root ports PCH actifs |
| **POST bloqué par la carte** | Un endpoint x8 dans un slot x1 a déjà bloqué un POST (raison du `safe_idle`) | Au boot, la flash = `safe_idle` (pas d'endpoint) ; le 2-HIP est en SRAM, perdu à la coupure |
| **BAR0 trop grand** | Le BIOS alloue le MMIO au POST | Garder le BAR0 du design ≤ 64 Kio (`Above 4G` sinon) |
| **Bifurcation absente** | Le B85 grand public ne la propose souvent pas | Pas de x8x8 ; x8 par le premier HIP, le second down (LED témoin) |
| **Instabilité Gen2** | Slot x1 PCH, câbles/hub | Forcer Gen1 pour le test |
| **Perte des réglages** | Pile CMOS faible | Noter les valeurs ; `Restore Defaults` pour revenir |

## 7. Capture VGA-USB (pour l'agent)

Le BIOS n'est visible qu'au POST/à l'écran de setup. Avec un convertisseur **VGA → USB** branché sur **hauru** (la machine de l'agent) :

1. Brancher le convertisseur ; repérer le périphérique : `ls /dev/video*` (hauru a déjà `video0..4` pour sa webcam ; le convertisseur est apparu en **`video5`**, nom « USB3.0 capture »). **Sans dépendance**, le script du dépôt capture directement :
   ```bash
   python3 scripts/capture_vga.py /dev/video5 /tmp/bios.png
   ```
   (V4L2 + PNG en Python stdlib ; testé le 2026-12-04 : 1920×1080 YUYV, 3,9 Mo.)
2. Capturer une image :
   ```bash
   ffmpeg -f v4l2 -i /dev/videoN -frames:v 1 /tmp/bios.png
   # ou, sans ffmpeg :
   v4l2-ctl --device /dev/videoN --stream-mmap --stream-count=1 --stream-to=/tmp/bios.raw
   ```
3. Lire l'image (l'agent) : `/tmp/bios.png` via l'outil image.
4. Pour le POST : redémarrer le rig et capturer en rafale (`-r 1` pendant 60 s) ; ou **laisser l'écran de setup ouvert** (il reste affiché) et capturer une image nette.

Si le convertisseur est branché sur le **rig**, capturer localement puis `scp` l'image sur hauru.

Pour la capture **en série** (navigation clavier, OCR, déduplication par empreinte),
utiliser l'outil public [`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture) ;
`scripts/capture_vga.py` ne prend qu'une image.

## 8. Journal

| Date | Fait | Mesure |
|---|---|---|
| 2026-12-03 | Doc créée ; état mesuré | BIOS 5.6.5 ; 11 devices ; 0 root port PCH ; 4/4 cartes en JTAG |

## 9. Captures

| Fichier | Contenu |
|---|---|
| [`captures/bios-main-800x600.png`](captures/bios-main-800x600.png) | Page **Main** de l'Aptio, 800×600, **noir sur gris** (palette réduite à 2 niveaux) |
| [`captures/bios-main-2x.png`](captures/bios-main-2x.png) | Même image ×2 (nearest), pour la lisibilité en documentation |

**Méthode.** Capture VGA-USB en **800×600 YUYV** (12 trames de chauffe, mmap correct), puis **median cut 4 couleurs sans dithering** et remappage : le boîtier décale le noir du BIOS vers un **bleu sombre** (≈ `#242484`) ; la composante bleue est ramenée au **noir pur** (`#000000`), le fond au gris `#9E9E9E`. Le résultat est net, sans anti-aliasing, et fidèle à la palette du BIOS (2 couleurs).

## Voir aussi

- [`bios/README.md`](bios/README.md) — les 165 écrans capturés et leur index.
- [`pcie-slots.md`](pcie-slots.md) — slots et largeur négociée.
- [`../../FPGA-Stratix-V/docs/inventaire-cartes.md`](../../FPGA-Stratix-V/docs/inventaire-cartes.md) — quelle carte est dans quel slot.
- [`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture) — outil de capture VGA-USB + OCR.
