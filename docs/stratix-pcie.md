# Carte Stratix dans le rig — réglages BIOS et diagnostic

> État au 2026-12-01 : une carte Stratix installée dans un slot PCIe empêche le
> rig de démarrer (écran noir). La carte n'est pas encore identifiée précisément
> dans l'inventaire : **noter le modèle exact, la révision et les connecteurs
> d'alimentation** avant de continuer.
>
> Le PCB montre **3 slots CPU** près du socket (beaucoup de pistes) et **5 slots
> PCH x1** plus éloignés. Les 3 slots CPU partagent les **16 lanes du CPU** :
> ils ne peuvent pas être x16 tous les trois. Le BIOS choisit la répartition
> (`x16`, `x8/x8` ou `x8/x4/x4`). Voir
> [`hardware.md`](hardware.md#64-les-8-slots--3-cpu-peg--5-pch-x1).

## 1. Avant d'insérer la carte

- [ ] Modèle exact de la carte Stratix (Stratix V, Stratix 10, PAC, carte
      tierce…), révision, consommation, connecteurs d'alimentation
      auxiliaire (6/8 broches, 12 V).
- [ ] Alimentation auxiliaire **branchée** ; PSU assez puissante et rail 12 V
      stable. Le slot PEG0 est limité à **75 W** ; une carte haut de gamme a
      souvent besoin de 150–300 W via connecteurs PCIe.
- [ ] Carte dans un **slot CPU** (près du socket), de préférence celui qui est
      câblé sur **PEG0/J6B2** (le slot le plus large), pas dans un slot PCH x1.
- [ ] Repérer le slot CPU occupé par le NIC : c'est très probablement `PEG0`.
      Le déplacer vers un slot PCH x1 et **retester le PXE** avant d'installer
      la carte.
- [ ] Écran branché sur la **sortie iGPU** de la carte mère, pas sur une
      hypothétique sortie de la carte Stratix.
- [ ] Pas de riser USB x1 : une carte Stratix se branche **directement** dans
      le slot x16, avec son alimentation auxiliaire.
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

- Pour **une seule carte x16** (Stratix) : `PEG0 = x16`, `PEG1 = PEG2 =
  Disabled`, carte dans le slot **PEG0** (le plus large, près du CPU).
- Si la carte est x8 ou x4, on peut utiliser `x8/x8` ou `x8/x4/x4`, mais la
  carte doit être dans le slot correspondant au port activé.
- Ne pas activer PEG1/PEG2 sans besoin : ils consomment des lanes et peuvent
  empêcher PEG0 d'être x16.
- `PEG0 Link Width` doit rester **Auto/x16** ; ne pas forcer x1/x4/x8.
- `PEG0 Bifurcation` doit rester **x16** pour une carte x16.

## 3. Arbre de diagnostic « écran noir »

### A. Aucun POST : pas de bruit, pas de voyant clavier, pas de ping

1. Couper l'alimentation, retirer la carte, démarrer sans elle : le rig doit
   booter en PXE. Si ce n'est pas le cas, le problème n'est pas la carte.
2. Vérifier l'**alimentation auxiliaire** de la carte et la puissance de la PSU.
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

## 7. Références utiles

- [`hardware.md`](hardware.md) — inventaire complet, topologie PCIe.
- [`runbook.md`](runbook.md) — exploitation du rig.
- Intel FPGA PCIe bring-up : vérifier l'énumération, les BAR, le link training
  et l'alimentation auxiliaire avant de suspecter le bitstream.
