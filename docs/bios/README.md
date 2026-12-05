# BIOS du rig — captures et menus

**165 écrans** capturés automatiquement (convertisseur VGA-USB, `/dev/video5`, 800×600),
archivés par empreinte perceptuelle : `captures/<sha256>.png` (palette VGA 16), `.txt` (OCR trié),
`.json` (blocs avec coordonnées), `manifest.json`.

## Méthode

- Visionneuse/capture web ([`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture), repo public) : image live + OCR + archivage.
- Palette VGA/EGA 16 couleurs (couleurs d'origine du BIOS) ; `--mono` pour noir sur gris.
- Navigation libre au clavier ; chaque écran stable et nouveau est capturé une seule fois.
- L'OCR (RapidOCR) fournit les **coordonnées** des blocs, ce qui permet de reconstituer la
  grille de caractères, les régions (en-tête, onglets, contenu, aide, pied), la barre de
  défilement et de fusionner les vues d'une même page prises à des défilements différents.

## Menus reconstitués

Voir [`menus.md`](menus.md) : 25 pages, 316 items, valeurs observées, section PCIe et tableau de preuve (165 captures).

## Index des écrans

| Hash | Blocs | Titre / première ligne | Fichiers |
|---|---|---|---|
| `0220ea9c64d02610` | 56 | Chipset | `.png` `.txt` `.json` |
| `02f271b3b9d9c7d3` | 57 | Chipset | `.png` `.txt` `.json` |
| `03e8a5ab1f79611b` | 58 | Chipset | `.png` `.txt` `.json` |
| `045ae5701b38f8ef` | 31 | Chipset | `.png` `.txt` `.json` |
| `06765520c7fdca83` | 31 | Main Advanced chipset security | `.png` `.txt` `.json` |
| `06bb1109a6c7a6ef` | 58 | Chipset | `.png` `.txt` `.json` |
| `0ad8aaeb7338cabc` | 25 | Chipset | `.png` `.txt` `.json` |
| `0f0ae7b3b76b01d5` | 29 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `0f9692f7a6c14fcf` | 33 | Advanced | `.png` `.txt` `.json` |
| `10d8164e2e9d8f08` | 49 | Chipset | `.png` `.txt` `.json` |
| `13d2caaadd6bab39` | 15 | Main AdvancedChipset | `.png` `.txt` `.json` |
| `1522e55ef4bc5dfb` | 35 | Advanced | `.png` `.txt` `.json` |
| `15d2fdac5e087e0d` | 58 | Chipset | `.png` `.txt` `.json` |
| `16c1bca03541c775` | 59 | Chipset | `.png` `.txt` `.json` |
| `1834bc65eb851d25` | 60 | Chipset | `.png` `.txt` `.json` |
| `1b60a62b661647d2` | 37 | Chipset | `.png` `.txt` `.json` |
| `1c3b5af8bea86cfc` | 56 | Chipset | `.png` `.txt` `.json` |
| `1cbdd5bc2c3a3fef` | 63 | Advanced | `.png` `.txt` `.json` |
| `1ef03ca8b47b93aa` | 58 | Chipset | `.png` `.txt` `.json` |
| `1f17b2be3c3352e9` | 58 | Advanced | `.png` `.txt` `.json` |
| `22f6c60e2137ed34` | 57 | Chipset | `.png` `.txt` `.json` |
| `23d9a2a9e905c023` | 58 | Chipset | `.png` `.txt` `.json` |
| `243ef57273132ba6` | 58 | Chipset | `.png` `.txt` `.json` |
| `25b80d989760be92` | 59 | Advanced | `.png` `.txt` `.json` |
| `260a20469b5e1cc6` | 39 | Chipset | `.png` `.txt` `.json` |
| `266caa3e413d9736` | 32 | Advanced | `.png` `.txt` `.json` |
| `27420b8cb37b395d` | 61 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `2933b3af30b6bcde` | 23 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `299a542352d396f6` | 58 | Chipset | `.png` `.txt` `.json` |
| `29ef384e7fe630a5` | 15 | Main AdvancedChipset | `.png` `.txt` `.json` |
| `2b3e8b96c8116492` | 33 | Main Advanced chipset security Boot | `.png` `.txt` `.json` |
| `2c61eaab6f403d87` | 59 | Chipset | `.png` `.txt` `.json` |
| `2cd2d259042088ac` | 32 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `2d8bd6de7680578f` | 34 | Chipset | `.png` `.txt` `.json` |
| `2e2d230fca054182` | 42 | Chipset | `.png` `.txt` `.json` |
| `2f838d5b5929a975` | 37 | Advanced | `.png` `.txt` `.json` |
| `300d5fd00b5cc261` | 22 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `309911e882358e39` | 58 | Chipset | `.png` `.txt` `.json` |
| `3496ad5dcb7d45d7` | 56 | Chipset | `.png` `.txt` `.json` |
| `3c8d69d6e8ac5fcf` | 33 | Advanced | `.png` `.txt` `.json` |
| `3fce250dafc2809a` | 56 | Chipset | `.png` `.txt` `.json` |
| `4065bacc0735f36c` | 58 | Chipset | `.png` `.txt` `.json` |
| `40ca966550f10c4e` | 39 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `41e8b09d1dcb15b0` | 30 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `456d5cb142357e99` | 58 | Chipset | `.png` `.txt` `.json` |
| `47a1b1235b16a4d2` | 58 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `48ef4b239412fd3d` | 35 | Advanced | `.png` `.txt` `.json` |
| `495eb4077509a59a` | 34 | Chipset | `.png` `.txt` `.json` |
| `496a1c2de96bb046` | 22 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `4c1195d28ca20625` | 29 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `4c6e163fd32e7945` | 29 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `4fdfd2228d21be40` | 58 | Advanced | `.png` `.txt` `.json` |
| `4ffd204e6f82dff2` | 18 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `5172d2e73a166ad2` | 32 | Chipset | `.png` `.txt` `.json` |
| `53da88c59acfa9c1` | 59 | Chipset | `.png` `.txt` `.json` |
| `549080ec82bf698d` | 62 | Chipset | `.png` `.txt` `.json` |
| `5547aad285aa8111` | 22 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `5547bb01e95a09ed` | 30 | Main Advanced chipset security Boot | `.png` `.txt` `.json` |
| `56861ce709bff6fe` | 57 | Chipset | `.png` `.txt` `.json` |
| `56ff6976ebbf8f9e` | 34 | Advanced | `.png` `.txt` `.json` |
| `57407fc1d4a5ae8e` | 33 | Advanced | `.png` `.txt` `.json` |
| `57af046afbf6a17e` | 59 | Chipset | `.png` `.txt` `.json` |
| `590fd06932fe638e` | 60 | Chipset | `.png` `.txt` `.json` |
| `5bd7a27fb6a56c52` | 57 | Chipset | `.png` `.txt` `.json` |
| `5c6313ea55888ecb` | 33 | Chipset | `.png` `.txt` `.json` |
| `6090421db90c73d7` | 59 | Chipset | `.png` `.txt` `.json` |
| `60b6ab44b6e49949` | 33 | Chipset | `.png` `.txt` `.json` |
| `60fd5050e28c72c4` | 58 | Chipset | `.png` `.txt` `.json` |
| `627c815ffeebd3b2` | 25 | Chipset | `.png` `.txt` `.json` |
| `671c9f1fca4abf98` | 53 | Main | `.png` `.txt` `.json` |
| `680261a54e237803` | 58 | Chipset | `.png` `.txt` `.json` |
| `688782bbf4eb2fc4` | 59 | Advanced | `.png` `.txt` `.json` |
| `69db6e1e5c08bf51` | 23 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `6a60013d6f0334c5` | 35 | Chipset | `.png` `.txt` `.json` |
| `6acc9f748fed885b` | 50 | Chipset | `.png` `.txt` `.json` |
| `6b2aa485871d8bb0` | 60 | Chipset | `.png` `.txt` `.json` |
| `6b817aa1106aec72` | 57 | Chipset | `.png` `.txt` `.json` |
| `6fa7a5cc2ff09ad1` | 39 | Advanced | `.png` `.txt` `.json` |
| `714b23ef43ba5f6b` | 37 | Chipset | `.png` `.txt` `.json` |
| `734e9dde82f7fa27` | 56 | Chipset | `.png` `.txt` `.json` |
| `75cfdf8f86a56b69` | 58 | Chipset | `.png` `.txt` `.json` |
| `7658f6915371f104` | 34 | Advanced | `.png` `.txt` `.json` |
| `7b7f28b87d5735f2` | 45 | Chipset | `.png` `.txt` `.json` |
| `7c8d2718e72232f2` | 59 | Advanced | `.png` `.txt` `.json` |
| `7d54371a564e007c` | 59 | Chipset | `.png` `.txt` `.json` |
| `7d6ac9fddce890a5` | 55 | Chipset | `.png` `.txt` `.json` |
| `7daaef7f068de41d` | 61 | Chipset | `.png` `.txt` `.json` |
| `82afe26fbd22ebd1` | 58 | Chipset | `.png` `.txt` `.json` |
| `82d684c999d63379` | 56 | Chipset | `.png` `.txt` `.json` |
| `8b08f1889de5b4b2` | 30 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `8c21b9937d59f3c7` | 54 | Chipset | `.png` `.txt` `.json` |
| `8d5963c65f2e3d3c` | 34 | Chipset | `.png` `.txt` `.json` |
| `93ae5074bc1e5fbb` | 56 | Chipset | `.png` `.txt` `.json` |
| `948c3b4a995d138e` | 57 | Chipset | `.png` `.txt` `.json` |
| `9523ebae774042a0` | 58 | Chipset | `.png` `.txt` `.json` |
| `96d184aa2147c750` | 32 | Advanced | `.png` `.txt` `.json` |
| `9781a7df2711f3e7` | 29 | Chipset | `.png` `.txt` `.json` |
| `9b46cb147a593a15` | 58 | Chipset | `.png` `.txt` `.json` |
| `9be3ba128a27dacd` | 35 | Advanced | `.png` `.txt` `.json` |
| `9e55b2ae4d70c4f9` | 60 | Chipset | `.png` `.txt` `.json` |
| `a00f80873a58c8f5` | 40 | Advanced | `.png` `.txt` `.json` |
| `a2445dc9950c041b` | 33 | Chipset | `.png` `.txt` `.json` |
| `a3d824bdeb13a84e` | 63 | Advanced | `.png` `.txt` `.json` |
| `a582bc962e091dd9` | 58 | Chipset | `.png` `.txt` `.json` |
| `a5ae50f5e00642dd` | 55 | Chipset | `.png` `.txt` `.json` |
| `a7ac3c31d985a06d` | 59 | Chipset | `.png` `.txt` `.json` |
| `a7dbe306b15f65d9` | 40 | Advanced | `.png` `.txt` `.json` |
| `a9611c3d43008e4c` | 56 | Chipset | `.png` `.txt` `.json` |
| `aa5ac00fcb2599d9` | 36 | Chipset | `.png` `.txt` `.json` |
| `ab7321f244eb2a65` | 29 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `abd5645d6d4f27a6` | 57 | Chipset | `.png` `.txt` `.json` |
| `ae92919c359b4923` | 60 | Chipset | `.png` `.txt` `.json` |
| `aea2dabe991e5c45` | 38 | Chipset | `.png` `.txt` `.json` |
| `af06d798519b273e` | 56 | Chipset | `.png` `.txt` `.json` |
| `b000a34ae6e60f29` | 22 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `b33bf1a22828cea6` | 58 | Chipset | `.png` `.txt` `.json` |
| `b8a89e8b2eee458c` | 59 | Chipset | `.png` `.txt` `.json` |
| `ba80ffdc4050ff4b` | 62 | Chipset | `.png` `.txt` `.json` |
| `bc9e26baf2f36fb0` | 33 | Chipset | `.png` `.txt` `.json` |
| `bcadd835676a5cae` | 22 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `bcdd21d380533541` | 56 | Chipset | `.png` `.txt` `.json` |
| `bec24f2df742a5be` | 29 | Chipset | `.png` `.txt` `.json` |
| `bf071fe572e11ff8` | 38 | Chipset | `.png` `.txt` `.json` |
| `c0e4bb5ec40127af` | 56 | Chipset | `.png` `.txt` `.json` |
| `c1bd0624a330306c` | 34 | Advanced | `.png` `.txt` `.json` |
| `c2bdd7f83ba7dbe4` | 58 | Chipset | `.png` `.txt` `.json` |
| `c90c1ffbec94c0ba` | 58 | Advanced | `.png` `.txt` `.json` |
| `c947ad9b4785cc7e` | 34 | Advanced | `.png` `.txt` `.json` |
| `c999a2b4c2755c8b` | 57 | Chipset | `.png` `.txt` `.json` |
| `c9e3eabdce26168b` | 37 | Chipset | `.png` `.txt` `.json` |
| `cb5d989489c30822` | 29 | Main Aduanced Chipset | `.png` `.txt` `.json` |
| `cbdb237fbc6f1cf5` | 58 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `cc5195fb2715f888` | 38 | Advanced | `.png` `.txt` `.json` |
| `d0a29a1fc8244b07` | 40 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `d13b2e5e861f02aa` | 56 | Chipset | `.png` `.txt` `.json` |
| `d1fb2ca5781e19ac` | 60 | Advanced | `.png` `.txt` `.json` |
| `d673e0736e92e785` | 31 | Main Advanced chipset security | `.png` `.txt` `.json` |
| `d6ba2283bbc4c2e5` | 30 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `da82506820661c3a` | 56 | Chipset | `.png` `.txt` `.json` |
| `db1ada95702bba57` | 33 | Chipset | `.png` `.txt` `.json` |
| `dc7a8b4b2cf5819a` | 60 | Chipset | `.png` `.txt` `.json` |
| `dc9739f4ec3c7456` | 56 | Chipset | `.png` `.txt` `.json` |
| `dcbb443de9886fc9` | 33 | Chipset | `.png` `.txt` `.json` |
| `ddbe88612b4da4ca` | 33 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `de86ff06fff7a615` | 33 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `deddb77f2d6567e3` | 34 | Chipset | `.png` `.txt` `.json` |
| `e304f706e35494b4` | 61 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `e39d02362d906fd6` | 58 | Chipset | `.png` `.txt` `.json` |
| `e3ac3ec4aa0839df` | 60 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `e57403f751ab99ac` | 24 | Chipset | `.png` `.txt` `.json` |
| `e58c4a42c0782ffa` | 22 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `e5c6cade45ccbe91` | 29 | Main Advanced Chipset SecurityBoot | `.png` `.txt` `.json` |
| `ea3fc27af368ffc7` | 31 | Chipset | `.png` `.txt` `.json` |
| `f60ac43eebb39f8a` | 59 | Advanced | `.png` `.txt` `.json` |
| `f6d5959b44c4adfa` | 50 | Chipset | `.png` `.txt` `.json` |
| `f80cf083d41e1cca` | 47 | Chipset | `.png` `.txt` `.json` |
| `fac64a2041627fba` | 59 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `fb6b7a4d02908270` | 61 | Chipset | `.png` `.txt` `.json` |
| `fc6a6edd09632c2f` | 36 | Chipset | `.png` `.txt` `.json` |
| `fcf0dbd2066ed194` | 23 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `fd0514e46d2b2ae3` | 34 | Main Advanced chipset security | `.png` `.txt` `.json` |
| `fd54df8ffc2c2a67` | 37 | Chipset | `.png` `.txt` `.json` |
| `fdf0d5fd5e8fce77` | 28 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `fe5c1164f86da326` | 30 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |
| `ff431e6bbfdb7bf6` | 28 | Apt io setup utility - Copyright c) 2o2o American Megatrends, Inc. | `.png` `.txt` `.json` |

## Réglages PCIe à appliquer (rappel)

D'après [`../bios-rig.md`](../bios-rig.md) :

- **PCH-IO Configuration → PCI Express Configuration** : root ports PCH 3–6 → *Enabled* (les 4 slots x1).
- **System Agent (SA) Configuration** : PEG / bifurcation x8x8 si proposé.
- **Above 4G Decoding** (PCI Subsystem) → *Enabled*.
- Ne jamais désactiver le PEG (la NIC = seul lien réseau).

## Voir aussi

- [`../bios-rig.md`](../bios-rig.md) — configuration PCIe et méthode de capture.
- [`../pcie-slots.md`](../pcie-slots.md) — slots et largeur négociée.
- [`../../../FPGA-Stratix-V/docs/inventaire-cartes.md`](../../../FPGA-Stratix-V/docs/inventaire-cartes.md) — registre des cartes.
- [`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture) — outil de capture VGA-USB + OCR.

