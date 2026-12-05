# Les slots PCIe du rig — inventaire et largeur négociée

> **Relevé du 2026-12-02** (rig `gw-b856d`, image stable). Outil : [`scripts/slots_pcie.sh`](../scripts/slots_pcie.sh).
> Ce document est la référence pour placer les cartes FPGA et interpréter le lien.

## 1. Le relevé

| Slot | Type | Bus | Largeur max (LnkCap) | Lien formé | Occupation |
|---|---|---|---|---|---|
| **J6B2** | PEG CPU | `00:01.0` | **x16 Gen3 (8 GT/s)** | **x1 2,5 GT/s** | **la NIC Realtek** (`01:00.0`) |
| J6B1 | PCH | `00:1c.3` | x1 | — | slot x1 |
| J6D1 | PCH | `00:1c.4` | x1 | — | slot x1 |
| J7B1 | PCH | `00:1c.5` | x1 | — | slot x1 |
| J8B4 | PCH | `00:1c.6` | x1 | — | slot x1 |

**Deux constats décisifs.**

1. **Le seul slot > x1 est le J6B2 (PEG CPU x16)** — et il est occupé par la **NIC
   Realtek**, qui n'y forme qu'un lien **x1** ! Pour tester une carte FPGA en x8, il
   faut **déplacer la NIC** vers un slot x1 (ou le garder en x1 sur un PCH) et mettre
   la carte dans le J6B2. Le LnkCap du slot est x16 : une carte x8 y formera **x8**.
2. **Les root ports PCH (`00:1c.*`) ne sont PAS énumérés** (`lspci` n'en montre aucun,
   alors que le DMI déclare les 5 slots « In Use »). Les 4 slots x1 sont donc
   **invisibles** pour le système : une carte dans un slot x1 **ne peut pas
   s'énumérer**, même avec un design valide. C'est un réglage **BIOS** (les ports
   PCIe du PCH / les slots x1), pas un problème de design FPGA. À vérifier avant
   tout test x1 : `setup` → PCIe/PCH → activer les root ports ; sinon, le J6B2 est
   le seul chemin.

## 2. Ce que la carte FPGA négocie

- La carte a **2 Hard IP PCIe x8** sur un connecteur x16 (les voies 0–7 et 8–15).
- **Le LTSSM négocie la largeur** : un design configuré **x8** (les 8 voies) forme
  **x8, x4, x2 ou x1** selon ce que le slot/le riser présente ; il n'y a **pas** besoin
  d'un bitstream par largeur. Le refclk (voie 0) et `npor` restent nécessaires.
- **Le x8x8** (les 2 HIP en x8+x8) exige que la **plateforme bifurque** le x16
  (BIOS/plan de voies). Sur un B85 grand public, la bifurcation x8x8 n'est pas
  acquise : à tester (`lspci -t` doit montrer 2 bus/fonctions distincts). Sans elle,
  la carte en J6B2 forme **x8** (le premier HIP), le second restant down.
- **Le repli « rien »** : lien down (riser sans voie, slot désactivé) → le HIP reste
  en reset, **aucun BAR prêt**, le BIOS ignore le device : le POST passe. C'est le
  comportement du `safe_idle`, mais **dans le même design** que le x8 — sans
  bitstream séparé, à condition que le lien down soit propre (pas de blocage du
  contrôleur de reset).
- **Le riser** : un riser x1 (mining) → le lien **x1** (le design s'y rabat) ; un
  riser sans voie (la carte seulement alimentée) → le lien **down** → mode inerte.

## 3. Le placement recommandé

1. **J6B2** : la carte FPGA (x8) — après avoir déplacé la NIC vers un slot x1.
2. **Slots x1** : les cartes suivantes, **après activation des root ports PCH au
   BIOS** (sinon invisibles).
3. **x8x8** : seulement si le BIOS/la carte mère le permet (à prouver par `lspci -t`).

## 4. Vérifier

Depuis Hauru (le script est envoyé au rig par SSH) :

```bash
make slots                # le tableau + l'alerte root ports
make slots ARGS=--json    # pour un journal de bringup
```

`scripts/slots_pcie.sh` peut aussi être copié sur le rig ou exécuté via
`ssh lab@gw-b856d.lab.rig 'bash -s' < scripts/slots_pcie.sh`.

## Voir aussi

- [`stratix-pcie.md`](stratix-pcie.md) — réglages BIOS (PEG, Above 4G) et diagnostic « écran noir ».
- [`../../FPGA-Stratix-V/docs/projet-pcie-auto.md`](../../FPGA-Stratix-V/docs/projet-pcie-auto.md) — négociation de largeur par le LTSSM, x8x8, repli inerte (dépôt local).
- [`../../FPGA-Stratix-V/docs/inventaire-cartes.md`](../../FPGA-Stratix-V/docs/inventaire-cartes.md) — quelle carte (SP-1…SP-4) est dans quel slot.
- [`../../FPGA-Stratix-V/safe_idle/README.md`](../../FPGA-Stratix-V/safe_idle/README.md) — bitstream inerte à programmer avant d'insérer une carte.
