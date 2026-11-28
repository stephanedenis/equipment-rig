# Expériences

Chaque sous-dossier est un projet FPGA autonome, créé depuis
[`template/`](template/) :

```sh
make new NAME=mon-projet
```

Le squelette contient un design Verilog, un testbench et un `Makefile`
yosys / nextpnr / icepack / openFPGALoader. Voir
[`template/README.md`](template/README.md) et
[`../docs/fpga-workflow.md`](../docs/fpga-workflow.md).

## Règles

- Committer les sources, les contraintes et le `Makefile` ; jamais `build/`.
- Un projet = un dossier, un `README.md` et un objectif mesurable.
- Les bitstreams et résultats vont dans `/var/lib/rig/artifacts/<projet>/` sur
  le nœud, pas dans git (sauf petit artefact de référence explicitement
  documenté).
- Les gros builds se font dans `/var/lib/rig/work/` (persistant) ou sur Hauru,
  puis sont copiés sur le nœud : la racine du nœud est un tmpfs de ~4 Go.

## Cycle typique

```sh
make new NAME=fft-demo
cd experiments/fft-demo
make lint sim          # sur Hauru, si verilator/iverilog sont installés
rsync -a --exclude build/ ./ lab@gw-b856d.lab.rig:/var/lib/rig/work/fft-demo/
make ssh CMD='cd /var/lib/rig/work/fft-demo && make synth pnr pack'
make ssh CMD='cd /var/lib/rig/work/fft-demo && make program'
```

Sur Hauru, la toolchain n'est pas installée par défaut : utiliser l'image du
nœud (`docker run --rm -v "$PWD:/w" -w /w equipment-rig/rootfs:trixie make sim`)
ou installer `yosys`, `iverilog`, `verilator` localement.
