# Workflow FPGA et accélérateurs

## Toolchain embarquée

| Outil | Usage | Paquet |
|---|---|---|
| `yosys` | synthèse Verilog | `yosys` |
| `nextpnr-ice40` | placement/routage iCE40 | `nextpnr-ice40` |
| `nextpnr-ecp5` | placement/routage ECP5 | `nextpnr-ecp5`, `fpga-trellis` |
| `nextpnr-gowin` | placement/routage Gowin | `nextpnr-gowin`, `python3-apycula` |
| `icepack` | bitstream iCE40 | `fpga-icestorm` |
| `ecppack` | bitstream ECP5 | `fpga-trellis` |
| `gowin_pack` | bitstream Gowin | `python3-apycula` |
| `openFPGALoader` | programmation JTAG/DFU | `openfpgaloader` |
| `iverilog` | simulation Verilog | `iverilog` |
| `verilator` | lint + simulation C++ | `verilator` |
| `ghdl` | simulation VHDL | `ghdl` |
| `gtkwave` | visualisation VCD | `gtkwave` |
| `openocd` | debug JTAG | `openocd` |
| `picocom`, `minicom` | consoles série | idem |
| `clinfo`, `pocl` | OpenCL CPU | `clinfo`, `pocl-opencl-icd` |

Versions installées :

```sh
yosys -V
nextpnr-ice40 --version
openFPGALoader --version
```

## Câbles et cartes

`openFPGALoader` gère la majorité des câbles FTDI :

```sh
openFPGALoader --list-cables
openFPGALoader --list-boards
```

Exemples :

| Carte | Commande de programmation |
|---|---|
| iCEstick / iCE40 générique | `openFPGALoader -b ice40_generic bitstream.bin` |
| ECP5 (OrangeCrab, ULX3S) | `openFPGALoader -b ecp5_evn bitstream.bit` (adapter la carte) |
| Gowin (Tang Nano 9K…) | `openFPGALoader -b tangnano9k bitstream.fs` |
| FT2232H générique | `openFPGALoader -c ft2232 bitstream.bit` |
| Digilent HS2/HS3 | `openFPGALoader -c digilent_hs2 bitstream.bit` |

Les règles udev de l'image donnent l'accès au groupe `plugdev` et à la session
locale (`uaccess`). Vérifier :

```sh
lsusb
ls -l /dev/bus/usb/*/*
```

## Flow iCE40 (template)

```sh
make new NAME=blinky
cd experiments/blinky

make lint        # verilator
make sim         # iverilog + vvp
make synth       # yosys -> build/top.json
make pnr         # nextpnr -> build/top.asc
make pack        # icepack -> build/top.bin
make program     # openFPGALoader
```

Le template cible `hx8k` / `ct256`. Surcharger :

```sh
make DEVICE=up5k PACKAGE=sg48 BOARD=ice40_generic program
```

## Flow ECP5

```sh
yosys -p "synth_ecp5 -top top -json build/top.json" rtl/top.v
nextpnr-ecp5 --25k --package CABGA256 --json build/top.json \
  --lpf constraints/pins.lpf --textcfg build/top.config
ecppack build/top.config build/top.bit
openFPGALoader -b ecp5_evn build/top.bit
```

## Flow Gowin

```sh
yosys -p "synth_gowin -top top -json build/top.json" rtl/top.v
nextpnr-gowin --family GW1N-9C --json build/top.json \
  --cst constraints/pins.cst --write build/top.pnr
gowin_pack -d GW1N-9C -o build/top.fs build/top.pnr
openFPGALoader -b tangnano9k build/top.fs
```

Adapter `--family` et `--device` à la puce réellement présente.

## Simulation

- **Verilator** : lint rapide, puis simulation C++ si besoin.
- **Icarus** : testbenches Verilog simples, VCD pour GTKWave.
- **GHDL** : VHDL, utile pour les IP existantes.

Sur 8 Go de RAM, Verilator sur un gros design peut consommer plusieurs Go.
Surveiller `free -h` et fermer les sessions inutiles.

## Toolchains constructeurs (persistantes)

Vivado, Quartus et Gowin EDA ne sont pas dans l'image : ils sont volumineux et
soumis à licence. Installer dans le partage persistant :

```sh
sudo mkdir -p /var/lib/rig/tools/xilinx
sudo chown -R lab:lab /var/lib/rig/tools
# installer Vivado dans /var/lib/rig/tools/xilinx/Vivado/<version>
```

`/etc/profile.d/rig-tools.sh` ajoute automatiquement
`/var/lib/rig/tools/*/bin` au `PATH`. Pour Vivado, créer un wrapper :

```sh
cat > /var/lib/rig/tools/bin/vivado <<'EOF'
#!/bin/sh
source /var/lib/rig/tools/xilinx/Vivado/2024.2/settings64.sh
exec vivado "$@"
EOF
chmod +x /var/lib/rig/tools/bin/vivado
```

La licence (fichier `.lic`) doit être placée dans l'environnement
`XILINXD_LICENSE_FILE`, par exemple via `/var/lib/rig/tools/xilinx/license.env`
sourcé par le wrapper. Ne jamais committer de licence dans le dépôt.

## Carte Stratix V (Storey Peak)

Le flow ci-dessus couvre les petites cartes iCE40/ECP5/Gowin. La carte
Microsoft **Storey Peak** (Stratix V GS) a son propre dépôt : `FPGA-Stratix-V`
(dépôt local `../../FPGA-Stratix-V`, pas de remote public). Il porte les designs,
les builds et la programmation :

- [`docs/toolchain.md`](../../FPGA-Stratix-V/docs/toolchain.md) — Quartus Standard
  21.1, licence, chaîne JTAG FT232H, hack 2ᵉ HIP `preload_me.so` ;
- [`tools/build_x8.sh`](../../FPGA-Stratix-V/tools/build_x8.sh) — Qsys,
  compilation, SVF ;
- [`tools/jtag_program_svf.sh`](../../FPGA-Stratix-V/tools/jtag_program_svf.sh) et
  [`tools/quartus_pgm_otma.sh`](../../FPGA-Stratix-V/tools/quartus_pgm_otma.sh) —
  programmation SRAM et flash (SFL, `.jic`, CRC) ;
- [`safe_idle/README.md`](../../FPGA-Stratix-V/safe_idle/README.md) — bitstream
  inerte et procédure flash complète.

**Le build Quartus se fait sur Hauru, pas sur le rig** (Celeron, 8 Go, pas de
licence) ; seul le SVF est copié dans `/var/lib/rig/tools/` pour la
programmation depuis le rig. Le registre des cartes (étiquette, sauvegarde,
slot) est [`../../FPGA-Stratix-V/docs/inventaire-cartes.md`](../../FPGA-Stratix-V/docs/inventaire-cartes.md).

## PCIe et accélérateurs

Avant d'insérer une carte, lire le placement et la largeur réellement négociée :
[`pcie-slots.md`](pcie-slots.md) et la procédure Stratix
[`stratix-pcie.md`](stratix-pcie.md).

Le Celeron G1840 **n'a pas de VT-d**. Le passthrough PCIe vers une VM n'est pas
supporté de façon fiable ; les cartes sont utilisées par l'hôte.

Approche recommandée :

1. identifier la carte : `lspci -Dnn`, `sudo lspci -vv -s <bdf>` ;
2. vérifier la largeur : `LnkSta: Speed 5GT/s, Width x1` (slot PCH) ou x16
   (slot CPU) ;
3. charger le driver noyau adapté, ou utiliser UIO/VFIO en mode `noiommu`
   **uniquement** pour du prototypage (pas d'isolation DMA) ;
4. mesurer : débit, latence, température, consommation (`turbostat`, `sensors`) ;
5. documenter le slot et la config dans `/var/lib/rig/artifacts/`.

Attention : `vfio-pci` sans IOMMU donne un accès DMA brut. Sur un segment
isolé, c'est acceptable pour un banc ; ne pas exposer ce nœud à un réseau non
maîtrisé dans cet état.

## Organisation du stockage persistant

```
/var/lib/rig/
├── work/<projet>/        sources, builds
├── artifacts/<projet>/   bitstreams, VCD, mesures, logs
├── tools/                toolchains constructeurs
└── logs/                 journaux à conserver
```

Exemple :

```sh
mkdir -p /var/lib/rig/work/blinky
rsync -a --exclude build/ ./ lab@gw-b856d.lab.rig:/var/lib/rig/work/blinky/
make ssh CMD='cd /var/lib/rig/work/blinky && make synth pnr'
```

## Reproductibilité

- Commit les sources, les contraintes et le `Makefile`, jamais `build/`.
- Noter la version de l'image : `cat /etc/rig-release` sur le nœud.
- Épingler les versions des outils constructeurs dans le README du projet.
- Archiver les bitstreams et les résultats dans `artifacts/`, pas dans le
  home du nœud.

## Sécurité électrique

- Ne jamais brancher/débrancher un câble JTAG ou une carte sous tension.
- Vérifier les tensions d'E/S (1,8 V vs 3,3 V) avant de relier un programmateur.
- Utiliser un bracelet antistatique et un plan de travail relié à la terre.
- Les risers x1 USB sont fragiles : ne pas les déplacer sous tension.

## Voir aussi

- [`pcie-slots.md`](pcie-slots.md) — placement des cartes et largeur négociée.
- [`stratix-pcie.md`](stratix-pcie.md) — réglages BIOS et diagnostic de la carte Stratix.
- [`../../FPGA-Stratix-V/docs/inventaire-cartes.md`](../../FPGA-Stratix-V/docs/inventaire-cartes.md) — registre des cartes.
- [`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture) — capture VGA-USB et OCR des menus BIOS.
