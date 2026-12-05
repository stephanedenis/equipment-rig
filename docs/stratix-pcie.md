# Carte Stratix dans le rig — réglages BIOS et diagnostic

> **Carte identifiée** : Microsoft **Storey Peak** `X930613-001` (Catapult v2),
> FPGA Stratix V GS `5SGSKF40I3LNAC`, connecteur PCIe x16, **2 Hard IP Gen3 x8**
> (voies 0-7 et 8-15), 4 Go DDR3 ECC, 2× QSFP+ 40G, refroidissement actif.
> Un seul endpoint x8 est visible sans bifurcation x8x8 ; la carte est
> **alimentée par le slot** (pas de connecteur auxiliaire dans le BOM).
> Références locales : `~/GitHub/FPGA-Stratix-V/docs/carte-storey-peak.md`
> et [ruurdk/storey-peak](https://github.com/ruurdk/storey-peak).
>
> **État** : 4 cartes avaient été installées dans les **4 derniers slots** (les
> 5 slots PCH x1, loin du CPU) → pas de démarrage. Ces cartes ont besoin de
> ports **CPU PEG x8**, pas de PCH x1.
>
> Le PCB montre **3 slots CPU** près du socket (beaucoup de pistes) et **5 slots
> PCH x1** plus éloignés. Les 3 slots CPU partagent les **16 lanes du CPU** :
> ils ne peuvent pas être x16 tous les trois. Le BIOS choisit la répartition
> (`x16`, `x8/x8` ou `x8/x4/x4`). Voir
> [`hardware.md`](hardware.md#64-les-8-slots--3-cpu-peg--5-pch-x1).
>
> **Hot-plug : non supporté sur cette carte mère.** `PEG0` expose
> `SltCap HotPlug- PwrCtrl- MRL-`, `/sys/bus/pci/slots` est vide et aucun
> module `pciehp` n'est chargé. Une insertion à chaud n'est pas sûre : couper
> l'alimentation et insérer **hors tension**.

## 0. Rendre la carte inoffensive au démarrage (`safe_idle`)

**À faire avant toute insertion dans un slot**, tant que la carte est encore sur
le banc de Hauru. Une Storey Peak d'usine se configure en **endpoint PCIe x8**
(BAR0 256 Mo) : dans un slot PCH x1, c'est ce qui bloque le POST. Le bitstream
[`safe_idle`](../../FPGA-Stratix-V/safe_idle/README.md) supprime tout le PCIe :

- aucun Hard IP PCIe, aucun transceiver, aucune BAR, aucune option ROM ;
- toutes les broches du connecteur laissées en **tri-state** (aucune sortie pilotée,
  seulement le pull-up faible du FPGA) ;
- seules deux LED de la carte sont pilotées (LED7 fixe = mode sûr, LED0 clignote).

La compilation, la programmation SRAM/flash (SFL, `.jic`) et le retour usine
sont décrits, avec les commandes à jour, dans
[`safe_idle/README.md`](../../FPGA-Stratix-V/safe_idle/README.md) (dépôt local
`FPGA-Stratix-V`) : cette procédure appartient au dépôt FPGA, elle n'est pas
dupliquée ici.

Une fois la carte dans un slot du rig : `lspci -Dnn | grep -i 1414` doit **ne
rien renvoyer**. Le slot est occupé mécaniquement, mais muet sur le bus — le
BIOS passe outre. Sauvegarder l'image d'usine avant la première écriture flash
(procédure et image publique dans le même
[`safe_idle/README.md`](../../FPGA-Stratix-V/safe_idle/README.md)).

## 1. Avant d'insérer la carte

- [ ] Carte **Storey Peak** : pas de connecteur d'alimentation auxiliaire dans
      le BOM ; elle est alimentée par le slot x16 (limite 75 W). Vérifier la
      puissance de la PSU si plusieurs cartes sont prévues.
- [ ] **Couper l'alimentation** avant insertion : pas de hot-plug sur cette
      carte mère.
- [ ] **Premier choix : slot CPU `PEG0/J6B2`**, celui qui est actuellement
      occupé par le NIC. Déplacer le NIC vers un slot PCH x1 et **retester le
      PXE** avant d'installer la carte.
- [ ] **Solution de repli** : deuxième slot CPU (`PEG1`), avec le BIOS en
      **x8/x8** ; le NIC reste sur PEG0 et le PXE n'est pas déplacé.
- [ ] Écran branché sur la **sortie iGPU** de la carte mère, pas sur une
      hypothétique sortie de la carte Stratix.
- [ ] Pas de riser USB x1 : une carte Stratix se branche **directement** dans
      un slot CPU x16.
- [ ] Sauvegarder les réglages BIOS actuels (photo/notes) avant modification.

## 2. Réglages BIOS prioritaires

Les noms exacts varient selon le BIOS AMI de cette carte générique. Chercher
dans `Advanced`, `Chipset`, `PCI Subsystem Settings`, `PEG Port Configuration`,
`Boot` et `Peripherals`.

| Réglage | Valeur à essayer | Pourquoi |
|---|---|---|
| **Above 4G Decoding** | **Enabled** | Une carte FPGA a souvent des BAR > 4 Go ; sans cela le POST peut se bloquer ou la carte n'est pas assignée. |
| **Memory Remap / 64-bit BAR** | Enabled | Alloue les BAR 64 bits au-dessus de 4 Go. |
| **Primary Display / Init Display First** | **IGFX / Onboard** | La carte Stratix n'a pas de sortie VGA ; si le BIOS l'initialise comme écran principal, l'écran reste noir. |
| **PEG0 Link Width** | **Auto** (ou x16) | Ne pas forcer x1/x2/x4/x8 si la carte est x16. |
| **PEG0 Bifurcation** | **x16** (pas x8x8, x8x4x4) | Une seule carte x16 ; la bifurcation peut empêcher le link training. |
| **PEG0 Max Link Speed** | Auto (essayer Gen3, puis Gen2/Gen1) | Un link training instable peut bloquer le POST ; Gen2/Gen1 sont des essais de repli. |
| **PEG1 / PEG2** | Disabled ou Auto | Ports CPU non utilisés ; ils partagent les 16 lanes du CPU. |
| **PEG ASPM** | Disabled | Stabilité, notamment avec une carte FPGA. |
| **PCIe Slot Option ROM** | Auto, puis **Disabled** si le POST bloque | Une option ROM absente ou boguée peut bloquer le BIOS. |
| **CSM Support** | Enabled (pour le PXE legacy) | Le rig boote en `undionly.kpxe` ; Secure Boot désactivé. |
| **PCIe AER** | Enabled (ou Auto) | Utile pour voir les erreurs de link training. |
| **SATA Controller** | Enabled | Contrôleur SATA attendu mais absent actuellement. |
| **SATA Mode** | AHCI | Standard. |
| **XHCI / USB 3.0** | Enabled ; XHCI Hand-off Enabled | Contrôleur USB 3.0 attendu mais absent actuellement. |
| **Restore on AC Power Loss** | Power On | Redémarrage après coupure. |

### Comprendre les menus PEG

- `PEG0`, `PEG1`, `PEG2` sont des **ports du contrôleur PCIe du CPU**, pas trois
  slots x16 indépendants. Les 16 lanes du CPU sont partagées.
- Les **3 slots CPU** près du socket sont câblés sur ces trois ports.
- Configurations classiques :

| Configuration | Slot CPU 1 | Slot CPU 2 | Slot CPU 3 |
|---|---|---|---|
| x16 | **x16** | désactivé | désactivé |
| x8/x8 | x8 | x8 | désactivé |
| x8/x4/x4 | x8 | x4 | x4 |

- **Storey Peak est une carte x8** (un Hard IP par endpoint). Elle peut donc
  fonctionner dans un slot x16 : le lien négociera x8.
- Pour **une seule carte** : `PEG0 = x16`, `PEG1 = PEG2 = Disabled`, carte dans
  le slot **PEG0** (le plus large, près du CPU). Le lien sera x8.
- **Repli sans déplacer le NIC** : carte dans le **deuxième slot CPU** (PEG1),
  BIOS en **x8/x8** (`PEG0 = x8`, `PEG1 = x8`, `PEG2 = Disabled`). Le NIC reste
  sur PEG0 en x1.
- **Deux cartes** : x8/x8 dans les slots CPU 1 et 2 (une carte par slot).
- **Trois cartes** : x8/x4/x4 ; la troisième tombe en x4, ce qui peut être
  insuffisant pour la Storey Peak.
- **Quatre cartes** : impossible directement sur les 3 ports PEG. Il faut un
  **riser PLX PEX8747** (x16 amont → plusieurs x8) ou un second hôte. Les 5
  slots PCH x1 ne conviennent pas : c'est l'erreur des 4 cartes dans les
  derniers slots.
- **Bifurcation x8x8** : nécessaire pour voir les **deux** Hard IP d'une même
  carte. Sans elle, un seul endpoint x8 est visible, ce qui suffit pour le flux
  NIPADA actuel.
- Ne pas activer PEG1/PEG2 sans besoin : ils consomment des lanes et peuvent
  empêcher PEG0 d'être x16.
- `PEG0 Link Width` doit rester **Auto/x16** ; ne pas forcer x1/x4/x8.
- `PEG0 Bifurcation` doit rester **x16** pour une carte seule.

## 3. Arbre de diagnostic « écran noir »

### A. Aucun POST : pas de bruit, pas de voyant clavier, pas de ping

1. Couper l'alimentation, retirer la carte, démarrer sans elle : le rig doit
   booter en PXE. Si ce n'est pas le cas, le problème n'est pas la carte.
2. Vérifier la **puissance de la PSU** et l'alimentation par le slot (la Storey
   Peak n'a pas de connecteur auxiliaire dans le BOM ; 75 W max par slot).
3. Remettre la carte dans **PEG0**, bien enfoncée, sans riser.
4. Effacer le CMOS (cavalier/pile) si le POST reste bloqué ; reconfigurer le
   PXE et Above 4G.
5. Tester la carte dans un autre PC si possible : un défaut de la carte ou de
   son alimentation est possible.

### B. POST mais écran noir

1. Brancher l'écran sur la **sortie iGPU** de la carte mère.
2. Mettre **Primary Display = IGFX/Onboard**.
3. Désactiver **PCIe Slot Option ROM** pour le slot occupé, si l'option existe.
4. Essayer **PEG0 Max Link Speed = Gen2** puis **Gen1**.
5. Vérifier que le rig répond au ping / que le PXE démarre : si oui, seul
   l'affichage est mal routé.

### C. Le système boote mais la carte est absente de `lspci`

```sh
lspci -Dnn
lspci -PP
sudo lspci -vv -s 01:00.0 | grep -E 'LnkCap|LnkSta|Region'
sudo dmesg | grep -iE 'pcie|aer|bar|resource'
```

- Vérifier **Above 4G Decoding** et les BAR dans `lspci -vv` (`Region ...`).
- Vérifier que la carte est dans PEG0, pas dans un slot PCH x1.
- Vérifier l'alimentation auxiliaire.
- Un lien qui reste en x1/x4 peut venir du slot, du riser ou d'un réglage de
  bifurcation.

### D. Le lien est x1/x4 au lieu de x16

- Slot PCH x1 : normal, la carte ne fera pas mieux.
- Slot PEG0 : vérifier `PEG0 Link Width`, la bifurcation, le câble/riser et la
  propreté du connecteur.
- Le link training peut être forcé en Gen2/Gen1 pour tester.

## 4. Après le boot

```sh
# Carte et topologie
lspci -Dnn
lspci -PP

# Largeur et vitesse négociées
sudo lspci -vv -s 01:00.0 | grep -E 'LnkCap|LnkSta'

# BAR assignées
sudo lspci -vv -s 01:00.0 | grep -E 'Region|Capabilities: \[.*\] Memory'

# Erreurs PCIe
sudo dmesg | grep -iE 'pcie|aer|bar|resource|link'
```

Pour une carte FPGA, la présence PCIe ne suffit pas : il faut ensuite le
driver/outil constructeur (OpenCL, XRT, `openFPGALoader`, etc.) et le bitstream
adapté. Ces outils ne sont pas dans l'image de base ; les installer dans
`/var/lib/rig/tools`.

### 4.1 Insertion à chaud : non

La carte mère **ne supporte pas le hot-plug PCIe** :

```text
PEG0 : SltCap HotPlug- PwrCtrl- MRL- Surprise-
/sys/bus/pci/slots : vide
modules pciehp : absents
```

Même si la carte Storey Peak possède un contrôleur hot-swap 12 V, le slot hôte
n'a ni commande de puissance, ni signal de présence, ni contrôleur hot-plug.
**Insérer une carte sous tension est risqué** (arc électrique, carte non
énumérée, BIOS qui se bloque). Toujours couper l'alimentation, insérer, puis
rallumer.

## 5. SATA et USB 3.0

Le PCH B85 possède un contrôleur SATA et un xHCI USB 3.0, mais **aucun des deux
n'est énuméré** actuellement :

```text
lspci -nn | grep -i sata   # vide
lspci -nn | grep -i xhci   # vide
```

Ils sont très probablement **désactivés dans le BIOS**. À activer :

- `SATA Controller(s)` = Enabled
- `SATA Mode` = AHCI
- `XHCI / USB 3.0` = Enabled
- `XHCI Hand-off` = Enabled
- `Legacy USB Support` = Enabled

Après activation, vérifier :

```sh
lspci -nn | grep -iE 'sata|usb'
# attendu : 00:1f.2 SATA, 00:14.0 xHCI
```

Attention : modifier le BIOS peut changer l'ordre de boot. Sauvegarder les
réglages et vérifier le PXE après chaque modification.

## 6. Pile RTC et heure

Constat du 2026-12-01 :

```text
RTC avant réglage : 2009-01-01 18:46 UTC
Heure système      : 2026-04-13 (source non identifiée)
```

L'heure système et le RTC ont été réglés à **2026-12-01 17:17 UTC** via
`date -u -s` puis l'ioctl `RTC_SET_TIME` (`hwclock` absent de l'image). Le RTC
lit maintenant la bonne date.

**Vérification à faire au prochain cycle power** :

```sh
cat /sys/class/rtc/rtc0/date /sys/class/rtc/rtc0/time
date -u -Is
```

- Si le RTC revient à **2009-01-01**, la pile CR2032 est morte ou faible :
  remplacer la pile, puis refaire le réglage.
- Si le RTC garde la date mais que l'heure système repart en 2026-04-13, un
  service de l'image écrase l'heure : chercher `systemd-timesyncd`,
  `fake-hwclock` ou un fichier d'horodatage sur la racine NFS.

## 7. Peut-on reprogrammer les cartes en x1 ?

**Techniquement oui, mais ce n'est pas un réglage de strap ni un simple
bitstream « x1 » à flasher.** La largeur PCIe est fixée par la configuration du
**Hard IP PCIe dans le bitstream FPGA**, pas par un cavalier ou un registre
d'EEPROM :

- le bitstream d'usine de la Storey Peak configure **2 Hard IP Gen3 x8** ;
- pour faire du x1, il faut un **nouveau design Quartus Standard 21.1** avec le
  Hard IP paramétré sur **1 lane**, puis réintégrer le design NIPADA, la DDR3,
  les QSFP, etc. ;
- il faut recompiler, programmer la flash de configuration (25Q256A) ou le FPGA
  par JTAG/FT232H, **après sauvegarde du firmware d'usine** ;
- le Hard IP Stratix V est paramétrable en x1/x2/x4/x8, mais il faut vérifier
  que le wrapper Microsoft et le ref design permettent bien un lien x1 sur la
  lane 0 du connecteur.

### À tester avant de reprogrammer

1. Mettre **une seule** carte dans un slot **PCH x1** (les 5 derniers slots).
2. Activer **Above 4G Decoding**, `Primary Display = IGFX`, et éventuellement
   désactiver l'Option ROM PCIe.
3. Démarrer et regarder :

   ```sh
   lspci -Dnn | grep -i 1414
   sudo lspci -vv -s <bus>:00.0 | grep -E 'LnkCap|LnkSta'
   ```

Si la carte apparaît en **x1**, le Hard IP d'usine accepte le down-training :
**inutile de reprogrammer**. Si elle n'apparaît pas, le bitstream x8 ne sait
probablement pas fonctionner en x1 ; il faut alors un bitstream x1 ou un autre
host.

### Les limites du x1

- **Bande passante** : sur le **PCH B85 (Gen2)**, un slot x1 plafonne à
  **~500 Mo/s** utiles ; sur PEG0 (CPU Gen3), un lien x1 atteindrait ~1 Go/s.
  Un x8 Gen3 mesure ~6,5 Go/s. Les 4 cartes dans les slots PCH x1 partagent
  donc un budget nettement plus faible.
- **Alimentation** : la carte est alimentée par le slot (pas d'auxiliaire dans
  le BOM). Un slot x1 est spécifié **25 W**, alors qu'un slot x16 peut fournir
  **75 W**. Reprogrammer en x1 ne change pas la consommation : 4 cartes
  peuvent toujours dépasser ce que les slots PCH peuvent fournir. Vérifier le
  câblage 12 V/Molex des slots de la carte de minage.
- **BIOS** : Above 4G reste nécessaire (4 BAR de 256 Mo), et les ports PCH
  doivent être activés.

### Comparaison des options

| Option | Cartes | Bande passante | Effort |
|---|---|---|---|
| 3 slots CPU PEG directs | 3 max | x8 + x8 + x4 | réglages BIOS PEG |
| Riser **PLX PEX8747** dans PEG0 x16 | 4 | 4 endpoints x8, partagés sur l'upstream x16 | achat du riser, alimentation |
| Reprogrammation x1 | 4 | 4× ~500 Mo/s (Gen2 PCH) | nouveau bitstream + flash des 4 cartes |
| Bitstream x8 d'usine dans slot PCH x1 | 4 | x1 si down-training | à tester, pas garanti |

**Recommandation** : pour 4 cartes, le **riser PLX PEX8747** est plus simple et
conserve le x8 ; la reprogrammation x1 n'a de sens que si le débit x1 suffit et
si l'alimentation des slots PCH est vérifiée. Dans tous les cas, **commencer par
une seule carte** dans PEG0 et valider l'énumération avant de toucher aux
bitstreams.

Le plan de développement du bitstream x1 est dans le dépôt voisin :
[`projet-pcie-x1.md`](../../FPGA-Stratix-V/docs/projet-pcie-x1.md) (projet `pcie_x1/`).

## 8. Références utiles

- [`hardware.md`](hardware.md) — inventaire complet, topologie PCIe.
- [`pcie-slots.md`](pcie-slots.md) — slots, NIC dans PEG0, largeur négociée.
- [`runbook.md`](runbook.md) — exploitation du rig.
- [`../../FPGA-Stratix-V/README.md`](../../FPGA-Stratix-V/README.md) — designs, builds et programmation (SVF, OpenOCD, 2ᵉ HIP) ; dépôt local, pas de remote public.
- [`../../FPGA-Stratix-V/docs/toolchain.md`](../../FPGA-Stratix-V/docs/toolchain.md) — Quartus 21.1, licence, chaîne JTAG FT232H.
- [`../../FPGA-Stratix-V/docs/inventaire-cartes.md`](../../FPGA-Stratix-V/docs/inventaire-cartes.md) — registre des quatre cartes.
- [`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture) — capture VGA-USB et OCR des menus BIOS.
- Intel FPGA PCIe bring-up : vérifier l'énumération, les BAR, le link training
  et l'alimentation auxiliaire avant de suspecter le bitstream.
