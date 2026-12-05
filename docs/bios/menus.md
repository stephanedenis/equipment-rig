# Menus du BIOS — AMI Aptio 5.6.5, carte B85-K

> Reconstitution de l'arbre des menus à partir de **165 captures d'écran** (800×600, convertisseur VGA-USB),
> sans accès à la machine. Chaque page, chaque item et chaque valeur ci-dessous provient d'un texte OCR
> (`docs/bios/captures/<sha256>.txt`) recoupé avec les coordonnées des blocs et, pour quelques valeurs
> ambiguës, avec les pixels de l'image. Rien n'est déduit d'une documentation externe : ce qui n'est pas
> dans les captures est marqué **non capturé**.

**Source des données.** `docs/bios/captures/` : 165 images `800×600` (palette VGA 16 couleurs), chacune
accompagnée de son OCR trié (`%4d %4d  texte`) et, pour deux d'entre elles, d'un JSON de blocs. Les noms de
fichiers sont des SHA-256 du contenu ; les tableaux citent le **hash court** (8 premiers caractères).

**Méthode.** (1) l'onglet actif est lu sur la barre d'onglets (segment gris sur fond bleu) ; (2) les vues d'une
même page sont regroupées par recouvrement de la suite de libellés (les libellés se répètent d'une vue à
l'autre, pas les valeurs) ; (3) les vues sont fusionnées en s'appuyant sur la grille régulière des lignes
(pas ≈ 19,4 px) et sur les libellés identiques ; (4) les menus déroulants sont détectés comme des rectangles
bleus pleins et exclus des items ; (5) les valeurs de la colonne x ≈ 317 sont appariées à la ligne du libellé
(tolérance ± 6 px).

## 1. Conventions de lecture

| Notation | Sens |
|---|---|
| `` `Enabled` `` | valeur lue dans la colonne de droite (x ≈ 317), crochets retirés |
| *non capturé* | l'item existe mais sa valeur n'apparaît dans aucune capture (ou elle est masquée) |
| *non lisible* | du texte est affiché mais l'OCR ne permet pas de le lire sûrement |
| `OCR : « … »` | forme brute du libellé ou de la valeur, conservée quand elle est bruitée |
| `abcdef12` | hash court d'une capture (`docs/bios/captures/abcdef12….txt`) |

**Vocabulaire OCR.** Les confusions les plus fréquentes sont corrigées sans changer le sens :
`PcI`/`Pci` → PCI, `usB`/`Us8` → USB, `Enab led`/`Enat led` → Enabled, `D isabled`/`Disab led` → Disabled,
`Conf iguration` → Configuration, `PEGO` → PEG 0, `c7` → C7, `Eoualization` → Equalization.
Quand la correction n'est pas certaine, la forme brute est conservée entre guillemets.

## 2. Arborescence

| Onglet | Niveau 1 | Niveau 2 | Niveau 3 | Niveau 4 |
|---|---|---|---|---|
| Main | Main | — | — | — |
| Advanced | Advanced (racine) | — | — | — |
| Advanced | Advanced (racine) | ACPI Settings | — | — |
| Advanced | Advanced (racine) | CSM Configuration | — | — |
| Advanced | Advanced (racine) | RTC Power On Configuration | — | — |
| Advanced | Advanced (racine) | SATA Configuration | — | — |
| Advanced | Advanced (racine) | SATA Configuration | Software Feature Mask Configuration | — |
| Advanced | Advanced (racine) | USB Configuration | — | — |
| Chipset | Chipset (racine) | — | — | — |
| Chipset | Chipset (racine) | PCH-IO Configuration | — | — |
| Chipset | Chipset (racine) | PCH-IO Configuration | PCH Azalia Configuration | — |
| Chipset | Chipset (racine) | PCH-IO Configuration | PCI Express Configuration | — |
| Chipset | Chipset (racine) | PCH-IO Configuration | PCI Express Configuration | PCI Express Root Port 1 |
| Chipset | Chipset (racine) | PCH-IO Configuration | USB Configuration | — |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | — | — |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | DMI/OPI Configuration | — |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | GT - Power Management Control | — |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | Graphics Configuration | — |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | Memory Configuration (non capturée) | Memory Information |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | PEG Port Configuration | — |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | PEG Port Configuration | PEG Gen3 Endpoint Hint Value each Lane |
| Chipset | Chipset (racine) | System Agent (SA) Configuration | PEG Port Configuration | PEG Gen3 RxCTLE Control |
| Boot | Boot Configuration | — | — | — |
| Security | Security | — | — | — |
| Save & Exit | Save & Exit | — | — | — |

Les pages racines (Main, Advanced, Chipset, Boot, Security, Save & Exit) n'ont pas de ligne de titre :
leur contenu commence directement par des items ou par une section en gras. Plusieurs pages filles
n'affichent pas non plus de titre et commencent par un item : PCH-IO Configuration, System Agent (SA)
Configuration, SATA Configuration, RTC Power On Configuration, Software Feature Mask Configuration.
Les autres portent leur titre sur la première ligne du contenu (y ≈ 64).

### Vue d'ensemble

| Onglet | Page | Parent | Items | Captures | Hash de référence |
|---|---|---|---:|---:|---|
| Main | Main | — | 21 | 1 | `671c9f1f` |
| Advanced | Advanced (racine) | — | 7 | 6 | `2933b3af` |
| Advanced | ACPI Settings | Advanced (racine) | 7 | 4 | `48ef4b23` |
| Advanced | RTC Power On Configuration | Advanced (racine) | 1 | 1 | `e58c4a42` |
| Advanced | SATA Configuration | Advanced (racine) | 30 | 13 | `1cbdd5bc` |
| Advanced | Software Feature Mask Configuration | SATA Configuration | 11 | 2 | `d0a29a1f` |
| Advanced | CSM Configuration | Advanced (racine) | 10 | 7 | `6fa7a5cc` |
| Advanced | USB Configuration | Advanced (racine) | 10 | 6 | `a00f8087` |
| Chipset | Chipset (racine) | — | 2 | 2 | `13d2caaa` |
| Chipset | System Agent (SA) Configuration | Chipset (racine) | 11 | 9 | `2d8bd6de` |
| Chipset | Graphics Configuration | System Agent (SA) Configuration | 11 | 6 | `f80cf083` |
| Chipset | DMI/OPI Configuration | System Agent (SA) Configuration | 9 | 3 | `1b60a62b` |
| Chipset | PEG Port Configuration | System Agent (SA) Configuration | 35 | 33 | `ba80ffdc` |
| Chipset | PEG Gen3 RxCTLE Control | PEG Port Configuration | 8 | 1 | `69db6e1e` |
| Chipset | PEG Gen3 Endpoint Hint Value each Lane | PEG Port Configuration | 16 | 1 | `7b7f28b8` |
| Chipset | Memory Information | System Agent (SA) Configuration → Memory Configuration (non capturée) | 34 | 13 | `590fd069` |
| Chipset | GT - Power Management Control | System Agent (SA) Configuration | 3 | 1 | `e57403f7` |
| Chipset | PCH-IO Configuration | Chipset (racine) | 9 | 6 | `dcbb443d` |
| Chipset | PCI Express Configuration | PCH-IO Configuration | 13 | 13 | `aea2dabe` |
| Chipset | PCI Express Root Port 1 | PCI Express Configuration | 23 | 19 | `57af046a` |
| Chipset | USB Configuration | PCH-IO Configuration | 18 | 4 | `8c21b993` |
| Chipset | PCH Azalia Configuration | PCH-IO Configuration | 3 | 4 | `ea3fc27a` |
| Boot | Boot Configuration | — | 7 | 6 | `fd0514e4` |
| Security | Security | — | 4 | 1 | `cb5d9894` |
| Save & Exit | Save & Exit | — | 13 | 3 | `2b3e8b96` |

**Total : 25 pages, 316 items** (y compris les en-têtes de section et les entrées de sous-menu, qui n'ont pas de valeur).

## 3. Détail des pages

### Onglet Main

#### Main

- Onglet : **Main** · Parent : **racine** · Captures : `671c9f1f`
- Page d'informations (lecture seule) ; sections en gras.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Choose the system default language »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | BIOS Information | — | en-tête de section |
| 2 | BIOS Vendor | `American Megatrends` |  |
| 3 | Core Version | `5.010` |  |
| 4 | Compliancy | `UEFI 2.4; PI 1.3` |  |
| 5 | Project Version | `B85-K 0.01 X64` |  |
| 6 | Processor Information | — | en-tête de section |
| 7 | Name | `Haswell` | OCR « Haswe 11 » |
| 8 | Brand String | `Intel(R) Celeron(R) CPU G1840 @ 2.80GHz` | sur deux lignes |
| 9 | Frequency | `2800 MHz` |  |
| 10 | Processor ID | `306c3` |  |
| 11 | Stepping | *non capturé* | non lisible |
| 12 | Number of Processors | `2Core(s) / 2Thread(s)` |  |
| 13 | Microcode Revision | *non capturé* | valeur non lue par l'OCR |
| 14 | GT Info | `GT1 (700 MHz)` |  |
| 15 | IGFX VBIOS Version | `1030` |  |
| 16 | Memory RC Version | `1.8.0.3` |  |
| 17 | Total Memory | `8192 MB (DDR3)` |  |
| 18 | Memory Frequency | `1333 MHz` |  |
| 19 | PCH Information | — | en-tête de section |
| 20 | Name | `LynxPoint` |  |
| 21 | PCH SKU | `B85` | OCR « 885 » ; lecture pixel « B85 » |

### Onglet Advanced

#### Advanced (racine)

- Onglet : **Advanced** · Parent : **racine** · Captures : `2933b3af`, `300d5fd0`, `496a1c2d`, `5547aad2`, `b000a34a`, `fcf0dbd2`
- Liste des sous-menus de l'onglet ; aucun item n'a de valeur.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « system AcpI Parameters. » ; « sATA Device options settings » ; « NVMe Device Options settings »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | CPU Configuration | — | sous-menu, page non capturée |
| 2 | ACPI Settings | — | sous-menu → page ACPI Settings |
| 3 | RTC Power On Configuration | — | sous-menu → page RTC Power On |
| 4 | SATA Configuration | — | sous-menu → page SATA |
| 5 | CSM Configuration | — | OCR « csh » ; sous-menu → page CSM |
| 6 | NVMe Configuration | — | sous-menu, page non capturée |
| 7 | USB Configuration | — | sous-menu → page USB (Advanced) |

#### ACPI Settings

- Onglet : **Advanced** · Parent : **Advanced (racine)** · Captures : `266caa3e`, `48ef4b23`, `96d184aa`, `c1bd0624`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable or Disable s3 video Repost » ; « Enables or Disables Ps2 KB/Mouse Wake Up » ; « Select the highest AcPI sleep state the system will enter when the SusPEND button is pressed. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Enable ACPI Auto Configuration | `Disabled` |  |
| 2 | Enable Hibernation | `Enabled` |  |
| 3 | ACPI Sleep State | `S1 (CPU Stop Clock)` |  |
| 4 | Lock Legacy Resources | `Disabled` |  |
| 5 | S3 Video Repost | `Disabled` |  |
| 6 | USB Wake Up | `Enabled` |  |
| 7 | PS2 Wake Up | `Disabled` |  |

#### RTC Power On Configuration

- Onglet : **Advanced** · Parent : **Advanced (racine)** · Captures : `e58c4a42`
- Une seule capture, menu déroulant ouvert : la valeur du seul item est lue deux fois.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable or disable system wake on alarm event. select Enable, system will wake on the hr::min::sec specif ied. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | RTC Power On Function | `Disabled` | OCR « [0 isabled] » ; menu déroulant : Disabled / Enabled / Dynamic Time — OCR : « RTC Pouer (n Function » |

#### SATA Configuration

- Onglet : **Advanced** · Parent : **Advanced (racine)** · Captures : `1cbdd5bc`, `1f17b2be`, `25b80d98`, `27420b8c`, `4fdfd222`, `688782bb`, `7c8d2718`, `a3d824bd`, `c90c1ffb`, `d1fb2ca5`, `e304f706`, `e3ac3ec4`, `f60ac43e`
- L'en-tête « Serial ATA Port N » porte l'état du port (Empty) ; les items du port suivent.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable or Disable sATA Port » ; « External sATA support. » ; « External sATA Support. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | SATA Controller(s) | `Enabled` |  |
| 2 | SATA Mode Selection | `AHCI` |  |
| 3 | SATA Test Mode | `Disabled` | OCR : « SATA TeSt MOCe » |
| 4 | Aggressive LPM Support | `Enabled` |  |
| 5 | SATA Controller Speed | `Default` | OCR « Defauit » |
| 6 | Software Feature Mask Configuration | — | sous-menu → page dédiée |
| 7 | Serial ATA Port 0 | `Empty` | en-tête de port ; état = Empty |
| 8 |   Software Preserve | `Unknown` |  |
| 9 |   Port 0 | `Enabled` | OCR : « Port o » |
| 10 |   Hot Plug | `Disabled` |  |
| 11 |   External SATA | `Disabled` |  |
| 12 |   SATA Device Type | `Solid State Drive` |  |
| 13 |   Spin Up Device | `Disabled` |  |
| 14 | Serial ATA Port 1 | `Empty` | en-tête de port |
| 15 |   Software Preserve | `Unknown` |  |
| 16 |   Port 1 | `Enabled` | OCR : « Port i » |
| 17 |   Hot Plug | `Disabled` |  |
| 18 |   External SATA | `Disabled` |  |
| 19 |   SATA Device Type | `Hard Disk Drive` |  |
| 20 |   Spin Up Device | `Disabled` |  |
| 21 | Serial ATA Port 2 | `Empty` | en-tête de port |
| 22 |   Software Preserve | `Unknown` |  |
| 23 |   Port 2 | `Enabled` |  |
| 24 |   Hot Plug | `Disabled` |  |
| 25 |   External SATA | `Disabled` |  |
| 26 |   SATA Device Type | `Hard Disk Drive` |  |
| 27 |   Spin Up Device | `Disabled` |  |
| 28 | Serial ATA Port 3 | `Empty` | en-tête de port ; fin de page partiellement capturée |
| 29 |   Software Preserve | `Unknown` | OCR « Unknoun » |
| 30 |   Port 3 | `Enabled` |  |

#### Software Feature Mask Configuration

- Onglet : **Advanced** · Parent : **SATA Configuration** · Captures : `40ca9665`, `d0a29a1f`
- Page atteinte depuis SATA Configuration ; aucune ligne de titre visible (première ligne = RAID0).
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable or disable RAIDo feature. » ; « If enabled, indicates the delay of the ORoM uI splash screen in a normal status. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | RAID0 | `Enabled` | OCR « [Enatb led] » |
| 2 | RAID1 | `Enabled` |  |
| 3 | RAID10 | `Enabled` |  |
| 4 | RAID5 | `Enabled` |  |
| 5 | Intel Rapid Recovery Technology | `Enabled` |  |
| 6 | OROM UI and BANNER | `Enabled` |  |
| 7 | HDD Unlock | `Enabled` |  |
| 8 | LED Locate | `Enabled` |  |
| 9 | IRRT Only on eSATA | `Enabled` |  |
| 10 | Smart Response Technology | `Enabled` |  |
| 11 | OROM UI Delay | *non capturé* | valeur masquée par le menu déroulant (commence par « 2 ») — OCR : « OROM VI Delay » |

#### CSM Configuration

- Onglet : **Advanced** · Parent : **Advanced (racine)** · Captures : `1522e55e`, `3c8d69d6`, `56ff6976`, `6fa7a5cc`, `7658f691`, `9be3ba12`, `c947ad9b`
- Titre lu dans l'OCR : « Compatibility Support Module Configuration »
- Titre complet : « Compatibility Support Module Configuration ».
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable/Disable Csh support. » ; « set display mode for option Rom » ; « Controls the execution of uEFI and Legacy PXE OpROM »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | CSM Support | `Enabled` | libellé non lu par l'OCR (valeur seule) |
| 2 | CSM16 Module Version | `07.76` |  |
| 3 | GateA20 Active | `Upon Request` | OCR « Upon Recuest » |
| 4 | Option ROM Messages | `Force BIOS` | OCR « Force BIos » |
| 5 | Boot Option Filter | `Legacy only` |  |
| 6 | Option ROM Execution | — | en-tête de section |
| 7 |   Network | *non capturé* | non lisible (masqué par le menu déroulant) |
| 8 |   Storage | *non capturé* | non lisible (masqué par le menu déroulant) |
| 9 |   Video | `Legacy` |  |
| 10 |   Other PCI Devices | `Legacy` | OCR « ILegacyl » |

#### USB Configuration

- Onglet : **Advanced** · Parent : **Advanced (racine)** · Captures : `0f9692f7`, `2f838d5b`, `57407fc1`, `a00f8087`, `a7dbe306`, `cc5195fb`
- Version « USB (Advanced) » pour la distinguer de Chipset → PCH-IO → USB Configuration.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable/Disable UsB Mass storage Driver support. » ; « us8 mass storage device start Unit command time-out. » ; « This is a workaround for oses without XHcI hand-off support. The XHcI ownership change should be claimed by XHcI »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | USB Module Version | `17` |  |
| 2 | USB Controllers | `1 XHCI` | ligne d'information |
| 3 | USB Devices | `1 Keyboard, 1 Hub` | ligne d'information |
| 4 | Legacy USB Support | `Enabled` |  |
| 5 | XHCI Hand-off | `Enabled` |  |
| 6 | USB Mass Storage Driver Support | `Enabled` |  |
| 7 | USB hardware delays and time-outs | — | en-tête de section |
| 8 |   USB Transfer Time-out | `20 sec` |  |
| 9 |   Device Reset Time-out | `20 sec` | OCR « 20 3e0 » dans une capture |
| 10 |   Device Power-up Delay | `Auto` |  |

### Onglet Chipset

#### Chipset (racine)

- Onglet : **Chipset** · Parent : **racine** · Captures : `13d2caaa`, `29ef384e`
- Deux captures partielles de la même page (transition d'écran) ; la page ne contient que deux items.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « PCH Parameters » ; « system Agent (sa) Parameters »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | System Agent (SA) Configuration | — | sous-menu → page SA |
| 2 | PCH-IO Configuration | — | sous-menu → page PCH-IO |

#### System Agent (SA) Configuration

- Onglet : **Chipset** · Parent : **Chipset (racine)** · Captures : `2d8bd6de`, `495eb407`, `4c1195d2`, `4c6e163f`, `8b08f188`, `ab7321f2`, `d6ba2283`, `deddb77f`, `fe5c1164`
- Pas de ligne de titre : la page commence par « System Agent Bridge Name ».
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Config Graphics sett ings. » ; « Control various DmI funct ions. » ; « Memory Conf iguration Parameters »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | System Agent Bridge Name | `Haswell` | OCR « Haswe 11 » |
| 2 | System Agent RC Version | `2.9.1.0` |  |
| 3 | VT-d Capability | `Unsupported` |  |
| 4 | CPU SA Audio Device (B0:D3:F0) | `Enabled` | OCR « (BO:D3:FO) » |
| 5 | Audio Vanilla Mode | `Enabled` | OCR « Audio vanilla Moce » |
| 6 | Above 4GB MMIO BIOS assignment | `Enabled` | OCR « Above 4G8 MMIo BIos assigment » |
| 7 | Graphics Configuration | — | sous-menu → page Graphics |
| 8 | DMI/OPI Configuration | — | sous-menu → page DMI/OPI |
| 9 | PEG Port Configuration | — | sous-menu → page PEG |
| 10 | Memory Configuration | — | sous-menu ; page intermédiaire non capturée |
| 11 | GT - Power Management Control | — | sous-menu → page GT |

#### Graphics Configuration

- Onglet : **Chipset** · Parent : **System Agent (SA) Configuration** · Captures : `260a2046`, `2e2d230f`, `714b23ef`, `bf071fe5`, `f80cf083`, `fd54df8f`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « This option is applicable for SFF only. » ; « Keep IcD enabled based on the setup opt ions. » ; « Graphics turbo Imon current values supported (14-31) »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | IGFX VBIOS Version | `1030` |  |
| 2 | IGFX Frequency | `700 MHz` |  |
| 3 | Graphics Turbo IMON Current | `31` | OCR « IMoN Cunnent » |
| 4 | Primary Display | `IGFX` |  |
| 5 | Internal Graphics | `Auto` |  |
| 6 | Aperture Size | `256MB` | OCR « [256M8] » (pixel : MB) |
| 7 | DVMT Pre-Allocated | `32M` |  |
| 8 | CD Clock Frequency | `540MHz` | OCR « cd Cik Frequency » |
| 9 | DVMT Total Gfx Mem | `256M` |  |
| 10 | Gfx Low Power Mode | `Enabled` |  |
| 11 | Primary IGFX Boot Display | `VBIOS Default` | OCR « VBIoS Defauit » |

#### DMI/OPI Configuration

- Onglet : **Chipset** · Parent : **System Agent (SA) Configuration** · Captures : `1b60a62b`, `6a60013d`, `8d5963c6`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable/Disable DMI IoT » ; « Enable DmI Extended Synchronizat ion. » ; « Enable or disable the control of Active state Power Management on sa sice of the DMI Link. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | DMI | `Gen2 X4` | ligne d'information |
| 2 | DMI Vc1 Control | `Disabled` | OCR « DMI Vci Control » |
| 3 | DMI Vp0 Control | `Enabled` | OCR « DMI Vep Control » |
| 4 | DMI Vcm Control | `Enabled` | OCR « DMI vcm Control » |
| 5 | DMI Link ASPM Control | `L0sL1` | OCR « [LOSL1] » / « [LOsLi] » |
| 6 | DMI Extended Synch Control | `Disabled` | OCR « [0 isab led] » |
| 7 | DMI Gen 2 | `Enabled` |  |
| 8 | DMI De-emphasis Control | *non capturé* | valeur non capturée |
| 9 | DMI IOT | *non capturé* | valeur non capturée |

#### PEG Port Configuration

- Onglet : **Chipset** · Parent : **System Agent (SA) Configuration** · Captures : `02f271b3`, `03e8a5ab`, `15d2fdac`, `16c1bca0`, `1834bc65`, `1ef03ca8`, `2c61eaab`, `3fce250d`, `456d5cb1`, `53da88c5`, `5bd7a27f`, `6090421d`, `60fd5050`, `6b2aa485`, `734e9dde`, `75cfdf8f`, `7daaef7f`, `9523ebae`, `9b46cb14`, `9e55b2ae`, `a582bc96`, `a5ae50f5`, `a7ac3c31`, `ae92919c`, `b33bf1a2`, `b8a89e8b`, `ba80ffdc`, `c0e4bb5e`, `d13b2e5e`, `dc7a8b4b`, `dc9739f4`, `e39d0236`, `fb6b7a4d`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enabled/Disabled PEG RxCEM Loopback Mode » ; « Enabled or disabled PEG Generate BDAt Margin Table. » ; « Always re-search Gen3 Preset even it has been done once. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | PEG 0 | `x1 Gen1` | ligne d'information : largeur/vitesse du lien PEG 0 — OCR : « PEGO » |
| 2 | PEG 0 - Gen X | `Auto` |  |
| 3 | PEG 1 | `Not Present` | OCR « PEGi » pour l'item voisin |
| 4 | PEG 1 - Gen X | `Auto` |  |
| 5 | PEG 2 | `Not Present` |  |
| 6 | PEG 2 - Gen X | `Auto` |  |
| 7 | Run-time C7 Allowed | `Disabled` | OCR « Run-time c7 A1lowed » |
| 8 | Enable PEG | `Enabled` |  |
| 9 | Detect Non-Compliance Device | `Disabled` | OCR « Non-Comoliance » |
| 10 | Program PCIe ASPM after OpROM | `Disabled` |  |
| 11 | PEG 0 De-emphasis Control | `-3.5 dB` | OCR illisible (« 8 5'8-] ») ; lu au pixel : [-3.5 dB] |
| 12 | PEG 1 De-emphasis Control | `-3.5 dB` | idem |
| 13 | PEG 2 De-emphasis Control | `-3.5 dB` | idem |
| 14 | PEG 0 - ASPM | `Auto` |  |
| 15 | PEG 1 - ASPM | `Auto` |  |
| 16 | PEG 2 - ASPM | `Auto` |  |
| 17 | PEG Sampler Calibrate | `Auto` | OCR « Samoler » |
| 18 | Swing Control | `Full` | OCR « [Fll] » / « [Fuil] » |
| 19 | PEG Gen3 Equalization | `Enabled` | OCR « Eoualization » |
| 20 | PEG Gen3 Root Port Preset value for each Lane | — | sous-menu, page non capturée |
| 21 | PEG Gen3 Endpoint Preset value each Lane | — | sous-menu, page non capturée |
| 22 | PEG Gen3 Endpoint Hint Value each Lane | — | sous-menu → page endpoint hint |
| 23 | Gen3 Eq Preset search | `Enabled` | OCR « Ec » |
| 24 | Always re-search Gen3 Eq Preset | `Enabled` |  |
| 25 | Number of Presets to test | `Auto` |  |
| 26 | Allow PERST# GPIO Usage | `Enabled` | OCR « A1loW PERST# GPI0 Usage » |
| 27 | Preset search Enable Voc | `Auto` | OCR « voc » |
| 28 | Jitter Dwell Time | `1000` | unité probable µs (aide), non lue dans la valeur |
| 29 | Jitter Error Target | *non capturé* | valeur non capturée |
| 30 | Voc Dwell Time | `10000` | unité probable µs (aide) |
| 31 | Voc Error Target | *non capturé* | valeur non capturée |
| 32 | Lane Reversal Support | `Auto` |  |
| 33 | Generate BDAT PEG Margin Data | `Disabled` |  |
| 34 | PEG RXCTLE Loopback Mode | `Disabled` | OCR « RXCEM LOOpBacK MOde » |
| 35 | PEG Gen3 RXCTLE Control | — | sous-menu → page RxCTLE |

#### PEG Gen3 RxCTLE Control

- Onglet : **Chipset** · Parent : **PEG Port Configuration** · Captures : `69db6e1e`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « PEG Gen3 RxCTLE setting for Bundleo (Laneo, Lanei). »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | PEG Gen3 RxCTLE for Bundle0 | *non capturé* | OCR « Bund1eo » |
| 2 | PEG Gen3 RxCTLE for Bundle1 | *non capturé* |  |
| 3 | PEG Gen3 RxCTLE for Bundle2 | *non capturé* |  |
| 4 | PEG Gen3 RxCTLE for Bundle3 | *non capturé* |  |
| 5 | PEG Gen3 RxCTLE for Bundle4 | *non capturé* |  |
| 6 | PEG Gen3 RxCTLE for Bundle5 | *non capturé* |  |
| 7 | PEG Gen3 RxCTLE for Bundle6 | *non capturé* |  |
| 8 | PEG Gen3 RxCTLE for Bundle7 | *non capturé* |  |

#### PEG Gen3 Endpoint Hint Value each Lane

- Onglet : **Chipset** · Parent : **PEG Port Configuration** · Captures : `7b7f28b8`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Lane o End point Hint value for Gens Equalizat ion. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Gen3 Endpoint Hint Lane 0 | *non capturé* |  |
| 2 | Gen3 Endpoint Hint Lane 1 | *non capturé* |  |
| 3 | Gen3 Endpoint Hint Lane 2 | *non capturé* |  |
| 4 | Gen3 Endpoint Hint Lane 3 | *non capturé* |  |
| 5 | Gen3 Endpoint Hint Lane 4 | *non capturé* |  |
| 6 | Gen3 Endpoint Hint Lane 5 | *non capturé* |  |
| 7 | Gen3 Endpoint Hint Lane 6 | *non capturé* |  |
| 8 | Gen3 Endpoint Hint Lane 7 | *non capturé* |  |
| 9 | Gen3 Endpoint Hint Lane 8 | *non capturé* |  |
| 10 | Gen3 Endpoint Hint Lane 9 | *non capturé* |  |
| 11 | Gen3 Endpoint Hint Lane 10 | *non capturé* |  |
| 12 | Gen3 Endpoint Hint Lane 11 | *non capturé* |  |
| 13 | Gen3 Endpoint Hint Lane 12 | *non capturé* |  |
| 14 | Gen3 Endpoint Hint Lane 13 | *non capturé* |  |
| 15 | Gen3 Endpoint Hint Lane 14 | *non capturé* |  |
| 16 | Gen3 Endpoint Hint Lane 15 | *non capturé* |  |

#### Memory Information

- Onglet : **Chipset** · Parent : **System Agent (SA) Configuration → Memory Configuration (non capturée)** · Captures : `0220ea9c`, `06bb1109`, `23d9a2a9`, `3496ad5d`, `549080ec`, `56861ce7`, `590fd069`, `7d54371a`, `82afe26f`, `82d684c9`, `948c3b4a`, `abd5645d`, `bcdd21d3`
- Titre observé « Memory Information » ; rattachement à « Memory Configuration » déduit, non observé. Une ligne vide suit le titre.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable or disable MRc fast hoot. » ; « Nmode support opt ion. » ; « Enable or disable DDR Ecc »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Memory RC Version | `1.8.0.3` |  |
| 2 | Memory Frequency | `1333 MHz` |  |
| 3 | Total Memory | `8192 MB (DDR3)` |  |
| 4 | Memory Voltage | `1.50v` |  |
| 5 | DIMM#0 | `8192 MB (DDR3)` |  |
| 6 | DIMM#1 | `Not Present` |  |
| 7 | DIMM#2 | `Not Present` |  |
| 8 | DIMM#3 | `Not Present` |  |
| 9 | CAS Latency (tCL) | *non capturé* | non lisible (masqué par le menu déroulant) |
| 10 | Minimum Delay Time | *non capturé* | non lisible (masqué) |
| 11 | CAS to RAS (tRCDmin) | *non capturé* | non lisible (masqué) |
| 12 | Row Precharge (tRPmin) | *non capturé* | non lisible (masqué) |
| 13 | Active to Precharge (tRAsmin) | `24` |  |
| 14 | XMP Profile 1 | `Not supported` |  |
| 15 | XMP Profile 2 | `Not Supported` |  |
| 16 | DIMM Profile | `Default DIMM profile` | OCR : « DIMM orofile » |
| 17 | Memory Frequency Limiter | `Auto` |  |
| 18 | ECC Support | `Enabled` |  |
| 19 | Max TOLUD | `Dynamic` |  |
| 20 | Enhanced Interleave Support | `Enabled` | OCR : « Enh Inter leave support » |
| 21 | RI Support | `Enabled` |  |
| 22 | DLL Weak Lock Support | `Enabled` |  |
| 23 | Enable RH Prevention | `Enabled` |  |
| 24 | Mc Lock | `Enabled` |  |
| 25 | Ch Hash Support | `Auto` |  |
| 26 | NMode Support | `Auto` |  |
| 27 | Memory Scrambler | `Enabled` |  |
| 28 | Rmt Crosser Support | `Disabled` |  |
| 29 | MRC Fast Boot | `Enabled` | OCR « Enata led » |
| 30 | DIMM Exit Mode | `Auto` |  |
| 31 | Memory Remap | `Enabled` | OCR « Memory Remarp » |
| 32 | Channel A DIMM Control | `Enable Both DIMMs` |  |
| 33 | Channel B DIMM Control | `Enable Both DIMMs` |  |
| 34 | GDXC Support | `Disabled` | OCR « GDXC SuoRt » |

#### GT - Power Management Control

- Onglet : **Chipset** · Parent : **System Agent (SA) Configuration** · Captures : `e57403f7`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Check to enable render standhy suport. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | GT Info | `GT1 (700 MHz)` | ligne d'information |
| 2 | RC6 (Render Standby) | `Enabled` | OCR « [Enat led] » |
| 3 | GT Overclocking Support | `Disabled` | OCR « Gt verclocking support » |

#### PCH-IO Configuration

- Onglet : **Chipset** · Parent : **Chipset (racine)** · Captures : `045ae570`, `41e8b09d`, `9781a7df`, `bec24f2d`, `dcbb443d`, `ff431e6b`
- Pas de ligne de titre : la page commence par « Intel PCH RC Version ».
- Aide observée (x ≈ 534, pour l'item sélectionné) : « select Ac power state when power is re-applied after a power failure. » ; « usB Conf igurat ion settings » ; « Control the Pci Exoress Root Port. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Intel PCH RC Version | `2.9.1.0` |  |
| 2 | Intel PCH SKU Name | `B85` | OCR « 885 » dans toutes les captures |
| 3 | Intel PCH Rev ID | `05/C2` |  |
| 4 | PCI Express Configuration | — | sous-menu → page PCI Express Configuration |
| 5 | USB Configuration | — | sous-menu → page USB (PCH) |
| 6 | PCH Azalia Configuration | — | sous-menu → page Azalia |
| 7 | PCI Express Root Port 4 | `Enabled` | item direct sous PCH-IO (rôle exact non expliqué par les captures) ; OCR « [Enablec] » |
| 8 | Serial IRQ Mode | `Continuous` | OCR « [Cont inuous] » |
| 9 | Restore AC Power Loss | `Power On` | menu déroulant : Power Off / Power On / Last State |

#### PCI Express Configuration

- Onglet : **Chipset** · Parent : **PCH-IO Configuration** · Captures : `2cd2d259`, `5172d2e7`, `5c6313ea`, `60b6ab44`, `a2445dc9`, `aa5ac00f`, `aea2dabe`, `bc9e26ba`, `c9e3eabd`, `db1ada95`, `ddbe8861`, `de86ff06`, `fc6a6edd`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable or disable PcI Express subtractive Decode. » ; « PcI Express Root Port 3 Sett ings. » ; « PcI Express Root Port 7 Sett ings. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | PCI Express Clock Gating | `Enabled` |  |
| 2 | DMI Link ASPM Control | `Enabled` |  |
| 3 | DMI Link Extended Synch Control | `Enabled` | OCR « sunch » |
| 4 | PCIE Root Port Function Swapping | `Enabled` | OCR « swapping/suapping » |
| 5 | Subtractive Decode | `Disabled` |  |
| 6 | PCI Express Root Port 1 | — | sous-menu → page Root Port 1 |
| 7 | PCI Express Root Port 2 | — | sous-menu, page non capturée |
| 8 | PCI Express Root Port 3 | — | sous-menu, page non capturée |
| 9 | PCI Express Root Port 4 | — | sous-menu, page non capturée |
| 10 | PCI Express Root Port 5 | — | sous-menu, page non capturée |
| 11 | PCI Express Root Port 6 | — | sous-menu, page non capturée |
| 12 | PCI Express Root Port 7 | — | sous-menu, page non capturée |
| 13 | PCI Express Root Port 8 | — | sous-menu, page non capturée |

#### PCI Express Root Port 1

- Onglet : **Chipset** · Parent : **PCI Express Configuration** · Captures : `1c3b5af8`, `22f6c60e`, `243ef572`, `299a5423`, `309911e8`, `4065bacc`, `47a1b123`, `57af046a`, `680261a5`, `6b817aa1`, `7d6ac9fd`, `93ae5074`, `a9611c3d`, `af06d798`, `c2bdd7f8`, `c999a2b4`, `cbdb237f`, `da825068`, `fac64a20`
- Seule page de root port ouverte ; les pages 2 à 8 n'ont pas été capturées.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « PcIE LTR Conf iguration Lock. » ; « select Pci Express port speed. » ; « Control the Pci Exoress Root Port. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | PCI Express Root Port 1 | `Enabled` |  |
| 2 | ASPM | `Auto` |  |
| 3 | L1 Substates | `L1.1 & L1.2` | OCR « [L1.1 8 L1.2] » ; une capture lit « & » — OCR : « Li substates » |
| 4 | URR | `Disabled` |  |
| 5 | FER | `Disabled` |  |
| 6 | NFER | `Disabled` |  |
| 7 | CER | `Disabled` |  |
| 8 | CTO | `Disabled` |  |
| 9 | SEFE | `Disabled` |  |
| 10 | SENFE | `Disabled` |  |
| 11 | SECE | `Disabled` |  |
| 12 | PME SCI | `Enabled` |  |
| 13 | Hot Plug | `Disabled` |  |
| 14 | PCIe Speed | `Auto` |  |
| 15 | Detect Non-Compliance Device | `Disabled` |  |
| 16 | Extra Bus Reserved | *non capturé* | valeur non affichée (aide : 0-7) |
| 17 | Reserved Memory | `10` |  |
| 18 | Prefetchable Memory | `10` |  |
| 19 | Reserved I/O | *non capturé* | valeur non affichée — OCR : « Reserved I/0 » |
| 20 | PCIE LTR | `Enabled` |  |
| 21 | PCIE LTR LOCK | `Disabled` |  |
| 22 | Snoop Latency Override | `Auto` |  |
| 23 | Non Snoop Latency Override | `Auto` |  |

#### USB Configuration

- Onglet : **Chipset** · Parent : **PCH-IO Configuration** · Captures : `10d8164e`, `6acc9f74`, `8c21b993`, `f6d5959b`
- Version « USB (PCH) » ; 14 ports déclarés.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Mode of operation of xhci controiier. » ; « Enabling/disabling trunk clock gat ing. » ; « Control each of the usB ports (o"i3) disabling. »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | USB Precondition | `Enabled` |  |
| 2 | XHCI Mode | `Enabled` |  |
| 3 | BTCG | `Enabled` | OCR « TEnab ledl » |
| 4 | USB Ports Per-Port Disable Control | `Enabled` | OCR « us Ports Per-Port Disabie Control » |
| 5 | USB Port #0 | `Enabled` |  |
| 6 | USB Port #1 | `Enabled` |  |
| 7 | USB Port #2 | `Enabled` |  |
| 8 | USB Port #3 | `Enabled` | valeur partiellement lue (« [E », « 31 ») |
| 9 | USB Port #4 | `Enabled` | valeur partiellement lue (« [E », « 31 ») |
| 10 | USB Port #5 | `Enabled` | valeur partiellement lue (« [E », « 31 ») |
| 11 | USB Port #6 | `Enabled` | valeur partiellement lue (« [E », « 31 ») |
| 12 | USB Port #7 | `Enabled` | valeur partiellement lue (« [E », « 31 ») |
| 13 | USB Port #8 | `Enabled` |  |
| 14 | USB Port #9 | `Enabled` |  |
| 15 | USB Port #10 | `Enabled` |  |
| 16 | USB Port #11 | `Enabled` |  |
| 17 | USB Port #12 | `Enabled` |  |
| 18 | USB Port #13 | `Enabled` |  |

#### PCH Azalia Configuration

- Onglet : **Chipset** · Parent : **PCH-IO Configuration** · Captures : `0ad8aaeb`, `627c815f`, `bcadd835`, `ea3fc27a`
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Enable or disable Azalia Docking support of Audio Controller. » ; « Enable or disable Power Management capability of Audio Controller. » ; « Enable or disable Power Management capability of Audio Controller . »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Azalia | `Enabled` |  |
| 2 | Azalia Docking Support | `Enabled` | OCR « Azalia Dock ing support » |
| 3 | Azalia PME | `Disabled` |  |

### Onglet Boot

#### Boot Configuration

- Onglet : **Boot** · Parent : **racine** · Captures : `06765520`, `4ffd204e`, `d673e073`, `e5c6cade`, `fd0514e4`, `fdf0d5fd`
- Une capture supplémentaire montre le menu déroulant de « Boot Option #1 ».
- Aide observée (x ≈ 534, pour l'item sélectionné) : « sets the system boot orcer » ; « select the keyboard Numlock state » ; « Enables or disables Quiet Boot opt ion »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Setup Prompt Timeout | *non capturé* | aucune valeur affichée dans les captures |
| 2 | Bootup NumLock State | `On` | OCR « [40] » dans une capture ; lecture pixel « [On] » |
| 3 | Quiet Boot | `Disabled` |  |
| 4 | Fast Boot | `Disabled` |  |
| 5 | Boot Option Priorities | — | en-tête de section |
| 6 |   Boot Option #1 | `Realtek PXE B01 D00` | menu déroulant : Realtek PXE B01 D00 / Disabled — OCR : « Boot option #i » |
| 7 | Network Device BBS Priorities | — | sous-menu, page non capturée |

### Onglet Security

#### Security

- Onglet : **Security** · Parent : **racine** · Captures : `cb5d9894`
- Titre lu dans l'OCR : « Password Description »
- Page de mots de passe ; un bloc de texte décrit les règles, les deux champs de mot de passe n'affichent pas de valeur lisible.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « set Administrator Password »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Minimum length | *non capturé* | ligne du bloc de règles ; aucune valeur affichée |
| 2 | Maximum length | `20` | ligne du bloc de règles |
| 3 | Administrator Password | *non capturé* | valeur non affichée — OCR : « Administraton Passuord » |
| 4 | User Password | *non capturé* | valeur non affichée |

### Onglet Save & Exit

#### Save & Exit

- Onglet : **Save & Exit** · Parent : **racine** · Captures : `0f0ae7b3`, `2b3e8b96`, `5547bb01`
- Items d'action (pas de valeurs) ; des menus déroulants sont ouverts dans certaines captures.
- Aide observée (x ≈ 534, pour l'item sélectionné) : « Attempts to Launch EFI shell application (shell.efi) from one of the available filesystem devices » ; « Attemots to Launch EfI shell application (shell.efi) from one of the available f ilesystem devices »

| # | Item | Valeur observée | Remarque / OCR |
|---:|---|---|---|
| 1 | Save Changes and Exit | — | action |
| 2 | Discard Changes and Exit | — | action |
| 3 | Save Changes and Reset | — | action |
| 4 | Discard Changes and Reset | — | action |
| 5 | Save Options | — | en-tête de section |
| 6 |   Save Changes | — | action |
| 7 |   Discard Changes | — | action |
| 8 | Restore Defaults | — | action |
| 9 | Save as User Defaults | — | action |
| 10 | Restore User Defaults | — | action |
| 11 | Boot Override | — | en-tête de section |
| 12 |   Realtek PXE B01 D00 | — | action |
| 13 | Launch EFI Shell from filesystem device | — | action |

## 4. Réglages PCIe

Cette section relie chaque réglage utile au banc (activer les slots x1, garder le PEG) à la page qui le
porte, à la valeur observée et à la capture qui la montre. **Aucune valeur n'est extrapolée** : quand la
capture ne montre pas l'état, la ligne dit *non capturé*.

### 4.1 Chaîne d'accès

- **Chipset** (page racine, 2 items)
  - **PCH-IO Configuration** — page sans titre, 9 items, 6 captures
    - **PCI Express Configuration** — 13 items, 13 captures
      - PCI Express Root Port 1 … 8 — seule la page du port 1 a été ouverte
    - USB Configuration — 18 items, 4 captures
    - PCH Azalia Configuration — 3 items, 4 captures
    - PCI Express Root Port 4 — item direct de PCH-IO, `Enabled`
  - **System Agent (SA) Configuration** — 11 items, 9 captures
    - Above 4GB MMIO BIOS assignment — `Enabled`
    - PEG Port Configuration — 35 items, 33 captures
    - DMI/OPI Configuration, Graphics Configuration, GT - Power Management Control

### 4.2 Réglages observés

| Page | Item | Valeur observée | Capture(s) |
|---|---|---|---|
| PCH-IO Configuration | Intel PCH SKU Name | `B85` | `41e8b09d`, `9781a7df`, `bec24f2d`, `ff431e6b` |
| PCH-IO Configuration | PCI Express Root Port 4 | `Enabled` | `41e8b09d`, `9781a7df`, `bec24f2d`, `ff431e6b` |
| PCI Express Configuration | PCI Express Clock Gating | `Enabled` | `2cd2d259`, `5c6313ea` |
| PCI Express Configuration | DMI Link ASPM Control | `Enabled` | `2cd2d259`, `5c6313ea` |
| PCI Express Configuration | DMI Link Extended Synch Control | `Enabled` | `2cd2d259`, `5c6313ea` |
| PCI Express Configuration | PCIE Root Port Function Swapping | `Enabled` | `2cd2d259`, `5c6313ea` |
| PCI Express Configuration | Subtractive Decode | `Disabled` | `2cd2d259`, `5c6313ea` |
| PCI Express Configuration | PCI Express Root Port 1…8 (liens) | *(aucune valeur affichée)* | `5c6313ea`, `2cd2d259` |
| PCI Express Root Port 1 | PCI Express Root Port 1 | `Enabled` | `47a1b123`, `57af046a`, `cbdb237f`, `fac64a20` |
| PCI Express Root Port 1 | PCIe Speed | `Auto` | `47a1b123`, `57af046a`, `cbdb237f`, `fac64a20` |
| PCI Express Root Port 1 | Hot Plug | `Disabled` | `47a1b123`, `57af046a`, `cbdb237f`, `fac64a20` |
| PCI Express Root Port 1 | ASPM | `Auto` | `47a1b123`, `57af046a`, `cbdb237f`, `fac64a20` |
| PCI Express Root Port 1 | L1 Substates | `L1.1 & L1.2` | `47a1b123`, `22f6c60e` |
| PCI Express Root Port 1 | PME SCI | `Enabled` | `47a1b123`, `57af046a`, `cbdb237f`, `fac64a20` |
| System Agent (SA) Configuration | Above 4GB MMIO BIOS assignment | `Enabled` | `8b08f188`, `2d8bd6de`, `fe5c1164` |
| System Agent (SA) Configuration | VT-d Capability | `Unsupported` | `8b08f188`, `2d8bd6de` |
| PEG Port Configuration | Enable PEG | `Enabled` | `03e8a5ab`, `1834bc65`, `456d5cb1` |
| PEG Port Configuration | PEG 0 (lien) | `x1 Gen1` | `03e8a5ab`, `02f271b3` |
| PEG Port Configuration | PEG 0 - Gen X | `Auto` | `03e8a5ab`, `1834bc65` |
| PEG Port Configuration | PEG 1 / PEG 2 | `Not Present` | `03e8a5ab`, `1834bc65` |
| PEG Port Configuration | PEG 0/1/2 De-emphasis Control | `-3.5 dB` | `1834bc65 (lecture pixel)`, `03e8a5ab` |
| PEG Port Configuration | PEG 0/1/2 - ASPM | `Auto` | `1834bc65`, `03e8a5ab` |

**Ce qui n'apparaît nulle part dans les 165 captures** : un item « Bifurcation » (x8x8 ou autre), un item
« Above 4G Decoding » sous ce libellé exact, un item « PCIe Speed » au niveau du PEG (seul « PEG 0 - Gen X »
existe), un réglage de vitesse PCH global autre que celui de chaque root port.

### 4.3 État des root ports : ce qui est prouvé, ce qui ne l'est pas

| Root port | État observé | Preuve |
|---|---|---|
| 1 | `Enabled` | page *PCI Express Root Port 1*, 1re ligne : `PcI Express Root Port 1` + `[Enab led]` (`47a1b123`) |
| 4 | `Enabled` | item direct de *PCH-IO Configuration* (`41e8b09d`, `9781a7df`, `bec24f2d`, `ff431e6b`) |
| 2 | *non capturé* | seul le lien de sous-menu est visible sur *PCI Express Configuration* (`5c6313ea`) |
| 3 | *non capturé* | seul le lien de sous-menu est visible sur *PCI Express Configuration* (`5c6313ea`) |
| 5 | *non capturé* | seul le lien de sous-menu est visible sur *PCI Express Configuration* (`5c6313ea`) |
| 6 | *non capturé* | seul le lien de sous-menu est visible sur *PCI Express Configuration* (`5c6313ea`) |
| 7 | *non capturé* | seul le lien de sous-menu est visible sur *PCI Express Configuration* (`5c6313ea`) |
| 8 | *non capturé* | seul le lien de sous-menu est visible sur *PCI Express Configuration* (`5c6313ea`) |

Autrement dit : les captures **prouvent** que les root ports 1 et 4 sont activés, et **ne prouvent rien**
pour les ports 2, 3, 5, 6, 7 et 8 — leurs pages n'ont jamais été ouvertes. C'est une limite importante
pour l'objectif « activer les 4 slots x1 » : le réglage est atteignable (les 8 entrées existent et sont
des sous-menus), mais l'état courant des ports 3, 5 et 6 (les trois autres ports de la plage 3–6 visée par le banc) n'est pas dans les
captures.

### 4.4 Lecture pour le banc

| Objectif du banc | Réglage à viser | État dans les captures |
|---|---|---|
| Slots x1 (PCH) | *PCH-IO → PCI Express Configuration → Root Port 3, 4, 5, 6* = Enabled | ports 1 et 4 visibles `Enabled` ; 3, 5, 6 **non capturés** |
| Vitesse des slots x1 | *Root Port N → PCIe Speed* = Auto | port 1 : `Auto` ; autres non capturés |
| PEG (NIC) | *Enable PEG* = Enabled, ne jamais désactiver | `Enabled` (`03e8a5ab`) ; lien `x1 Gen1` |
| Bifurcation x8x8 | — | **absent des captures** (aucun item de ce nom) |
| Above 4G | *SA → Above 4GB MMIO BIOS assignment* = Enabled | déjà `Enabled` (`8b08f188`) |
| IOMMU / VT-d | *SA → VT-d* | `VT-d Capability = Unsupported` : pas de réglage IOMMU visible |

### 4.5 Trois constats principaux

1. **Le PEG est actif et le lien est déjà négocié** : `Enable PEG = Enabled` (`03e8a5ab`),
   `PEG 0 = x1 Gen1`, `PEG 1`/`PEG 2 = Not Present` (`03e8a5ab`, `02f271b3`). La NIC du banc est sur ce
   lien ; le désactiver couperait le seul accès réseau.
2. **Above 4G est déjà activé** sous le libellé propre à cette carte : `Above 4GB MMIO BIOS assignment`
   = `Enabled` (`8b08f188`). Il n'y a **pas** d'item « Above 4G Decoding » ; c'est cet item qui en tient
   lieu.
3. **Les root ports existent mais leur état n'est prouvé que pour 1 et 4** : la page *PCI Express
   Configuration* liste bien `PCI Express Root Port 1` à `8` (`5c6313ea`), mais seules les pages des
   ports 1 (`47a1b123`) et l'entrée directe du port 4 sur PCH-IO (`41e8b09d`) montrent un état ; les
   ports 3, 5 et 6 — les trois autres de la plage 3–6 visée — restent **non capturés**.

## 5. Tableau pages × captures

Une ligne par capture (165). *Blocs* = nombre de blocs OCR du fichier `.txt` ; *items* = nombre de lignes
de libellé reconnues sur la page dans cette vue (les vues défilées n'en montrent qu'une partie).

| Page | Capture | Blocs | Items visibles |
|---|---|---:|---:|
| Main | `671c9f1f` | 53 | 21 |
| Advanced (racine) | `2933b3af` | 23 | 7 |
| Advanced (racine) | `300d5fd0` | 22 | 7 |
| Advanced (racine) | `496a1c2d` | 22 | 7 |
| Advanced (racine) | `5547aad2` | 22 | 7 |
| Advanced (racine) | `b000a34a` | 22 | 7 |
| Advanced (racine) | `fcf0dbd2` | 23 | 6 |
| ACPI Settings | `266caa3e` | 32 | 8 |
| ACPI Settings | `48ef4b23` | 35 | 8 |
| ACPI Settings | `96d184aa` | 32 | 8 |
| ACPI Settings | `c1bd0624` | 34 | 8 |
| RTC Power On Configuration | `e58c4a42` | 22 | 1 |
| SATA Configuration | `1cbdd5bc` | 63 | 24 |
| SATA Configuration | `1f17b2be` | 58 | 24 |
| SATA Configuration | `25b80d98` | 59 | 24 |
| SATA Configuration | `27420b8c` | 61 | 24 |
| SATA Configuration | `4fdfd222` | 58 | 24 |
| SATA Configuration | `688782bb` | 59 | 23 |
| SATA Configuration | `7c8d2718` | 59 | 24 |
| SATA Configuration | `a3d824bd` | 63 | 24 |
| SATA Configuration | `c90c1ffb` | 58 | 24 |
| SATA Configuration | `d1fb2ca5` | 60 | 24 |
| SATA Configuration | `e304f706` | 61 | 24 |
| SATA Configuration | `e3ac3ec4` | 60 | 24 |
| SATA Configuration | `f60ac43e` | 59 | 24 |
| Software Feature Mask Configuration | `40ca9665` | 39 | 11 |
| Software Feature Mask Configuration | `d0a29a1f` | 40 | 11 |
| CSM Configuration | `1522e55e` | 35 | 10 |
| CSM Configuration | `3c8d69d6` | 33 | 10 |
| CSM Configuration | `56ff6976` | 34 | 10 |
| CSM Configuration | `6fa7a5cc` | 39 | 11 |
| CSM Configuration | `7658f691` | 34 | 11 |
| CSM Configuration | `9be3ba12` | 35 | 11 |
| CSM Configuration | `c947ad9b` | 34 | 10 |
| USB Configuration | `0f9692f7` | 33 | 13 |
| USB Configuration | `2f838d5b` | 37 | 13 |
| USB Configuration | `57407fc1` | 33 | 13 |
| USB Configuration | `a00f8087` | 40 | 13 |
| USB Configuration | `a7dbe306` | 40 | 13 |
| USB Configuration | `cc5195fb` | 38 | 13 |
| Chipset (racine) | `13d2caaa` | 15 | 2 |
| Chipset (racine) | `29ef384e` | 15 | 2 |
| System Agent (SA) Configuration | `2d8bd6de` | 34 | 11 |
| System Agent (SA) Configuration | `495eb407` | 34 | 11 |
| System Agent (SA) Configuration | `4c1195d2` | 29 | 10 |
| System Agent (SA) Configuration | `4c6e163f` | 29 | 10 |
| System Agent (SA) Configuration | `8b08f188` | 30 | 11 |
| System Agent (SA) Configuration | `ab7321f2` | 29 | 10 |
| System Agent (SA) Configuration | `d6ba2283` | 30 | 10 |
| System Agent (SA) Configuration | `deddb77f` | 34 | 11 |
| System Agent (SA) Configuration | `fe5c1164` | 30 | 10 |
| Graphics Configuration | `260a2046` | 39 | 12 |
| Graphics Configuration | `2e2d230f` | 42 | 12 |
| Graphics Configuration | `714b23ef` | 37 | 12 |
| Graphics Configuration | `bf071fe5` | 38 | 12 |
| Graphics Configuration | `f80cf083` | 47 | 12 |
| Graphics Configuration | `fd54df8f` | 37 | 12 |
| DMI/OPI Configuration | `1b60a62b` | 37 | 10 |
| DMI/OPI Configuration | `6a60013d` | 35 | 10 |
| DMI/OPI Configuration | `8d5963c6` | 34 | 10 |
| PEG Port Configuration | `02f271b3` | 57 | 24 |
| PEG Port Configuration | `03e8a5ab` | 58 | 24 |
| PEG Port Configuration | `15d2fdac` | 58 | 24 |
| PEG Port Configuration | `16c1bca0` | 59 | 25 |
| PEG Port Configuration | `1834bc65` | 60 | 24 |
| PEG Port Configuration | `1ef03ca8` | 58 | 24 |
| PEG Port Configuration | `2c61eaab` | 59 | 24 |
| PEG Port Configuration | `3fce250d` | 56 | 24 |
| PEG Port Configuration | `456d5cb1` | 58 | 24 |
| PEG Port Configuration | `53da88c5` | 59 | 25 |
| PEG Port Configuration | `5bd7a27f` | 57 | 23 |
| PEG Port Configuration | `6090421d` | 59 | 24 |
| PEG Port Configuration | `60fd5050` | 58 | 24 |
| PEG Port Configuration | `6b2aa485` | 60 | 25 |
| PEG Port Configuration | `734e9dde` | 56 | 24 |
| PEG Port Configuration | `75cfdf8f` | 58 | 24 |
| PEG Port Configuration | `7daaef7f` | 61 | 24 |
| PEG Port Configuration | `9523ebae` | 58 | 24 |
| PEG Port Configuration | `9b46cb14` | 58 | 24 |
| PEG Port Configuration | `9e55b2ae` | 60 | 25 |
| PEG Port Configuration | `a582bc96` | 58 | 25 |
| PEG Port Configuration | `a5ae50f5` | 55 | 24 |
| PEG Port Configuration | `a7ac3c31` | 59 | 24 |
| PEG Port Configuration | `ae92919c` | 60 | 24 |
| PEG Port Configuration | `b33bf1a2` | 58 | 24 |
| PEG Port Configuration | `b8a89e8b` | 59 | 25 |
| PEG Port Configuration | `ba80ffdc` | 62 | 25 |
| PEG Port Configuration | `c0e4bb5e` | 56 | 24 |
| PEG Port Configuration | `d13b2e5e` | 56 | 24 |
| PEG Port Configuration | `dc7a8b4b` | 60 | 24 |
| PEG Port Configuration | `dc9739f4` | 56 | 24 |
| PEG Port Configuration | `e39d0236` | 58 | 24 |
| PEG Port Configuration | `fb6b7a4d` | 61 | 25 |
| PEG Gen3 RxCTLE Control | `69db6e1e` | 23 | 9 |
| PEG Gen3 Endpoint Hint Value each Lane | `7b7f28b8` | 45 | 17 |
| Memory Information | `0220ea9c` | 56 | 24 |
| Memory Information | `06bb1109` | 58 | 24 |
| Memory Information | `23d9a2a9` | 58 | 24 |
| Memory Information | `3496ad5d` | 56 | 22 |
| Memory Information | `549080ec` | 62 | 23 |
| Memory Information | `56861ce7` | 57 | 23 |
| Memory Information | `590fd069` | 60 | 24 |
| Memory Information | `7d54371a` | 59 | 23 |
| Memory Information | `82afe26f` | 58 | 24 |
| Memory Information | `82d684c9` | 56 | 23 |
| Memory Information | `948c3b4a` | 57 | 23 |
| Memory Information | `abd5645d` | 57 | 24 |
| Memory Information | `bcdd21d3` | 56 | 23 |
| GT - Power Management Control | `e57403f7` | 24 | 4 |
| PCH-IO Configuration | `045ae570` | 31 | 9 |
| PCH-IO Configuration | `41e8b09d` | 30 | 9 |
| PCH-IO Configuration | `9781a7df` | 29 | 9 |
| PCH-IO Configuration | `bec24f2d` | 29 | 9 |
| PCH-IO Configuration | `dcbb443d` | 33 | 9 |
| PCH-IO Configuration | `ff431e6b` | 28 | 9 |
| PCI Express Configuration | `2cd2d259` | 32 | 13 |
| PCI Express Configuration | `5172d2e7` | 32 | 13 |
| PCI Express Configuration | `5c6313ea` | 33 | 14 |
| PCI Express Configuration | `60b6ab44` | 33 | 14 |
| PCI Express Configuration | `a2445dc9` | 33 | 14 |
| PCI Express Configuration | `aa5ac00f` | 36 | 14 |
| PCI Express Configuration | `aea2dabe` | 38 | 14 |
| PCI Express Configuration | `bc9e26ba` | 33 | 14 |
| PCI Express Configuration | `c9e3eabd` | 37 | 14 |
| PCI Express Configuration | `db1ada95` | 33 | 14 |
| PCI Express Configuration | `ddbe8861` | 33 | 14 |
| PCI Express Configuration | `de86ff06` | 33 | 14 |
| PCI Express Configuration | `fc6a6edd` | 36 | 14 |
| PCI Express Root Port 1 | `1c3b5af8` | 56 | 23 |
| PCI Express Root Port 1 | `22f6c60e` | 57 | 23 |
| PCI Express Root Port 1 | `243ef572` | 58 | 23 |
| PCI Express Root Port 1 | `299a5423` | 58 | 23 |
| PCI Express Root Port 1 | `309911e8` | 58 | 23 |
| PCI Express Root Port 1 | `4065bacc` | 58 | 23 |
| PCI Express Root Port 1 | `47a1b123` | 58 | 23 |
| PCI Express Root Port 1 | `57af046a` | 59 | 23 |
| PCI Express Root Port 1 | `680261a5` | 58 | 23 |
| PCI Express Root Port 1 | `6b817aa1` | 57 | 23 |
| PCI Express Root Port 1 | `7d6ac9fd` | 55 | 23 |
| PCI Express Root Port 1 | `93ae5074` | 56 | 23 |
| PCI Express Root Port 1 | `a9611c3d` | 56 | 23 |
| PCI Express Root Port 1 | `af06d798` | 56 | 23 |
| PCI Express Root Port 1 | `c2bdd7f8` | 58 | 23 |
| PCI Express Root Port 1 | `c999a2b4` | 57 | 23 |
| PCI Express Root Port 1 | `cbdb237f` | 58 | 23 |
| PCI Express Root Port 1 | `da825068` | 56 | 23 |
| PCI Express Root Port 1 | `fac64a20` | 59 | 23 |
| USB Configuration | `10d8164e` | 49 | 19 |
| USB Configuration | `6acc9f74` | 50 | 19 |
| USB Configuration | `8c21b993` | 54 | 19 |
| USB Configuration | `f6d5959b` | 50 | 19 |
| PCH Azalia Configuration | `0ad8aaeb` | 25 | 4 |
| PCH Azalia Configuration | `627c815f` | 25 | 4 |
| PCH Azalia Configuration | `bcadd835` | 22 | 4 |
| PCH Azalia Configuration | `ea3fc27a` | 31 | 4 |
| Boot Configuration | `06765520` | 31 | 8 |
| Boot Configuration | `4ffd204e` | 18 | 1 |
| Boot Configuration | `d673e073` | 31 | 8 |
| Boot Configuration | `e5c6cade` | 29 | 8 |
| Boot Configuration | `fd0514e4` | 34 | 8 |
| Boot Configuration | `fdf0d5fd` | 28 | 8 |
| Security | `cb5d9894` | 29 | 13 |
| Save & Exit | `0f0ae7b3` | 29 | 12 |
| Save & Exit | `2b3e8b96` | 33 | 13 |
| Save & Exit | `5547bb01` | 30 | 13 |

## 6. Limites

- **Couverture partielle des sous-pages.** 6 pages vues depuis un menu n'ont jamais été ouvertes :
  *CPU Configuration*, *NVMe Configuration*, *Memory Configuration* (intermédiaire),
  *PEG Gen3 Root Port Preset value*, *PEG Gen3 Endpoint Preset value*, *Network Device BBS Priorities*.
- **Root ports 2, 3, 5, 6, 7, 8** : jamais ouverts ; leur état Enabled/Disabled et leur vitesse ne sont
  pas dans les captures. Seuls 1 et 4 sont prouvés activés.
- **Menus déroulants.** 102 captures ont un menu ouvert (rectangle bleu) qui masque la colonne des valeurs
  sur 5 à 7 lignes. Les valeurs ainsi cachées sont marquées *non lisible* (par exemple `CAS Latency (tCL)`,
  `Minimum Delay Time`, `Network`/`Storage` du CSM, `OROM UI Delay`).
- **Valeurs non affichées ou non lues** : `Setup Prompt Timeout` (aucune valeur à l'écran), `Stepping`,
  `Microcode Revision`, `Extra Bus Reserved`, `Reserved I/O`, `Jitter Error Target`, `Voc Error Target`,
  `DMI De-emphasis Control`, `DMI IOT`, `Administrator Password`, `User Password`.
- **OCR bruité.** Les libellés sont donnés sous forme normalisée avec la forme brute entre guillemets
  quand elle est ambiguë. Trois valeurs ont été relues au pixel parce que l'OCR se trompait :
  `PCH SKU = B85` (lu « 885 » : le premier glyphe est un `B` à barre verticale, pas un `8`),
  `Bootup NumLock State = On` (lu « [40] ») et `-3.5 dB` (lu « 8 5'8-] »).
- **Deux JSON seulement.** Sur les 165 captures, deux possèdent un `.json` de blocs ; le reste de la
  reconstitution s'appuie sur les `.txt` (y, x, texte) et sur les images pour les cas ambigus.
- **Doublons et vues partielles.** Certaines captures sont des images de transition (13 à 18 blocs) ;
  elles n'ont été utilisées que pour la page *Chipset (racine)*, et signalées comme telles.
- **Pas de vérification par utilisation.** Aucune valeur n'a été confirmée en quittant le BIOS ni par
  `lspci` : ce document décrit ce que les captures montrent, pas l'effet des réglages.
- **Aide contextuelle.** Le panneau de droite (x ≈ 534) décrit l'item **sélectionné**, pas la ligne
  courante ; les phrases citées ne peuvent donc pas être rattachées à un item avec certitude.
