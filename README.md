# equipment-rig — banc FPGA sans disque (GW-B856D)

Ancien *rig* de minage reconverti en nœud d'expérimentation **FPGA et cartes
d'accélération**. La machine n'a pas de disque : elle démarre en PXE depuis
**Hauru**, qui sert également de serveur de contrôle, de build et de stockage
persistant.

> **État déployé au 2026-12-01** : le rig tourne sur l'image stable en racine
> NFS **lecture seule**, sans overlayroot actif. `/var/lib` n'est donc pas
> inscriptible, `systemd-logind` échoue et chaque session SSH paie ~25 s.
> La description ci-dessous est la **cible** ; l'état réel et la reprise sont
> suivis dans [l'incident overlayroot](docs/INCIDENT-2026-12-01-overlayroot.md)
> et la [baseline réseau](docs/network-baseline-2026-12-01.md).

```
        Internet / box 192.168.1.1
                    │
             enp0s25 │ 192.168.1.101
              ┌─────┴────────────── Hauru (openSUSE Tumbleweed) ──────────────┐
              │  dnsmasq : DHCP + TFTP (10.42.0.1)                            │
              │  NFS     : images (ro) + état par nœud (rw)                    │
              │  firewalld : zone trusted + NAT vers la box                    │
              └─────┬──────────────────────────────────────────────────────────┘
             enp6s0 │ 10.42.0.1/24  (segment isolé, pas de passerelle par défaut)
                    │
              ┌─────┴──────┐
              │  GW-B856D  │  Celeron G1840 · 8 Go · pas de disque
              └────────────┘  PXE → iPXE → noyau + initrd → root NFS + overlay
```

## Principe

1. Le rig démarre en PXE sur son unique NIC Realtek (BIOS legacy ou UEFI).
2. dnsmasq lui donne `10.42.0.21`, le chargeur iPXE puis le menu de boot.
3. Le noyau monte `/` en **NFS lecture seule** depuis Hauru.
4. `overlayroot` pose un **tmpfs** par-dessus : la racine est inscriptible mais
   volatile. **Un reboot remet la machine à zéro.** (cible ; voir l'état déployé
   ci-dessus)
5. Seul `/var/lib/rig` (export NFS dédié, accessible en écriture) survit aux
   reboots : sources, bitstreams, résultats, outils constructeurs.
6. Hauru pilote le tout en SSH/Ansible : `make status`, `make ssh`,
   `make logs`, `make ansible`.

## Matériel

| Élément | Valeur |
|---|---|
| Carte | `INTEL B85 V5.51` (DMI), plateforme B85 LGA1150 générique ; « GW-B856D » est le nom de projet |
| CPU | Intel Celeron G1840 — Haswell, 2 cœurs / 2 threads, 2,8 GHz, 2 Mo L3 |
| RAM | 8 Go DDR3-1333 SODIMM, **1 module sur 4**, single-channel (max 32 Go) |
| Disque | **aucun** — pas de contrôleur SATA énuméré ; démarrage réseau |
| Réseau | Realtek RTL8168evl, 1 Gb/s, PXE ; NIC derrière `PEG0` (lien x1) |
| PCIe | **3 slots CPU PEG** (16 lanes Gen3 partagées) + **5 slots PCH x1** ; 8 connecteurs x16 mécaniques, 5 décrits par le DMI |
| Alimentation | ATX, 1 cordon ; pas de BMC/IPMI ni de télémétrie |
| Contrôle | power via prise pilotée (`power/hook`, non installée) |
| Rôle | FPGA iCE40/ECP5/Gowin, JTAG, PCIe, accélérateurs, prototypage |

Inventaire détaillé, versions BIOS/ME/microcode et topologie PCIe :
[`docs/hardware.md`](docs/hardware.md) · données structurées
[`inventory/gw-b856d.yml`](inventory/gw-b856d.yml) · collecte brute
[`inventory/raw/gw-b856d-2026-12-01.txt`](inventory/raw/gw-b856d-2026-12-01.txt).

Placement des cartes et largeur de lien réellement négociée :
[`docs/pcie-slots.md`](docs/pcie-slots.md).

## Démarrage rapide

Prérequis sur Hauru : `git`, `docker` (build sans root), `make`, `python3`.
Les paquets serveur (`dnsmasq`, `nfs-kernel-server`, `ipxe-bootimgs`,
`syslinux`) sont installés par `sudo make setup`.

```sh
git clone git@github.com:stephanedenis/equipment-rig.git
cd equipment-rig

make keys                  # clé SSH Hauru -> rig (secrets/, non commité)
make render                # génère build/pxe, build/tftp, build/ansible
make image                 # construit la rootfs Debian dans Docker (sans root)

sudo make setup            # NIC dédiée, dnsmasq, NFS, firewalld, NAT
sudo make publish          # installe rootfs + noyau dans /srv/rig

make leases                # après le premier boot : relever la MAC du rig
# renseigner RIG_MAC dans config/rig.env
make render && sudo make setup

make wait && make ssh      # attendre puis ouvrir une session sur le rig
```

Séquence détaillée et exploitation courante : [`docs/runbook.md`](docs/runbook.md).

## Après le premier boot

Le rig apparaît avec une adresse dynamique (`make leases`). Pour obtenir
l'adresse fixe `10.42.0.21` et le nom `gw-b856d.lab.rig` :

```sh
make leases
# éditer RIG_MAC="..." dans config/rig.env
make render
sudo make setup            # recharge dnsmasq
```

Aucune configuration n'est nécessaire sur le rig : tout est dans l'image.

## Arborescence

```
config/rig.env          source unique de vérité (IP, MAC, chemins, options)
pxe/                    templates dnsmasq, exports NFS, menu iPXE, PXELINUX
image/                  Dockerfile + overlay de la rootfs (sshd, networkd, udev…)
scripts/                render, build, publish, setup, doctor, rigctl, lint
ansible/                inventaire rendu + playbooks (base, toolchain, sécurité)
experiments/template/   squelette Verilog + flow yosys/nextpnr/iverilog
docs/                   architecture, matériel, réseau, runbook, sécurité, ADR
power/                  hook de prise pilotée (non commité)
build/                  artefacts générés (ignoré par git)
secrets/                clé privée SSH (ignoré par git)
```

## Commandes

| Commande | Effet |
|---|---|
| `make doctor` | diagnostic lecture seule de Hauru, de l'image publiée et (par SSH) de la racine overlay / logind du nœud |
| `make render` | rend les configs depuis `config/rig.env` |
| `make image` | build Docker + export de la rootfs et du noyau |
| `sudo make setup` | configure Hauru (NIC, DHCP/TFTP, NFS, firewall, NAT) |
| `sudo make publish` | extrait la rootfs et copie noyau/initrd dans `/srv/rig` |
| `sudo make deploy` | `setup` + `publish` |
| `make leases` | baux DHCP du segment lab |
| `make slots` | inventaire PCIe du rig (slots, LnkCap/LnkSta) |
| `make status` / `make ssh` / `make logs` / `make reboot` | contrôle du rig |
| `make power ACTION=on` | power via `power/hook` (prise pilotée) |
| `make ansible` | provisioning/vérification Ansible |
| `make new NAME=mon-projet` | crée `experiments/mon-projet` |
| `make lint` / `make check` | shellcheck, yamllint, ansible-lint, doctor |

## Persistance

| Chemin | Support | Survit au reboot |
|---|---|---|
| `/` | NFS ro + overlay tmpfs | non |
| `/var/lib/rig` | NFS rw `state/gw-b856d` | **oui** |
| `/var/lib/rig/work` | idem | sources et builds à conserver |
| `/var/lib/rig/tools` | idem | Vivado, Quartus, Gowin EDA… |
| `/var/lib/rig/artifacts` | idem | bitstreams, mesures, résultats |
| journaux | tmpfs | non (utiliser `make logs` avant reboot) |

## Sécurité

Le segment `10.42.0.0/24` est **physiquement isolé** : il ne relie que Hauru et
le rig. SSH est en clé uniquement, root désactivé, `lab` dispose de sudo sans
mot de passe (nœud jetable, réseau dédié). Les exports NFS sont limités au
segment, avec `no_root_squash` — nécessaire pour une racine NFS, acceptable
uniquement dans ce contexte. Détails et limites :
[`docs/security.md`](docs/security.md).

## Limites connues

- La MAC du rig n'est pas connue tant qu'il n'a pas démarré : le premier boot
  se fait en bail dynamique.
- Le BIOS d'une carte de minage est capricieux : PXE legacy à privilégier,
  Secure Boot à désactiver si UEFI. Voir [`docs/troubleshooting.md`](docs/troubleshooting.md).
- Le Celeron G1840 n'a pas de VT-d : pas de passthrough PCIe fiable depuis une
  VM sur ce nœud. Le matériel PCIe est utilisé directement par l'hôte.
- Les outils constructeurs (Vivado, Quartus) ne sont pas dans l'image : les
  installer dans `/var/lib/rig/tools`, qui est persistant.
- L'overlay tmpfs est plafonné à ~50 % de la RAM (4 Go). Les gros builds
  doivent écrire dans `/var/lib/rig/work`.
- **État actuel** : image stable en racine NFS ro, overlayroot WIP ; `make doctor`
  signale désormais `node / is nfs`, `/var/lib` en lecture seule et
  `systemd-logind` en échec. Voir
  [`INCIDENT-2026-12-01-overlayroot.md`](docs/INCIDENT-2026-12-01-overlayroot.md).

## Documentation

- [Architecture](docs/architecture.md)
- [Matériel et BIOS](docs/hardware.md)
- [BIOS du rig — configuration PCIe](docs/bios-rig.md)
- [Captures des menus BIOS](docs/bios/README.md)
- [Slots PCIe et largeur négociée](docs/pcie-slots.md)
- [Carte Stratix / PEG / Above 4G](docs/stratix-pcie.md)
- [Inventaire structuré](inventory/gw-b856d.yml)
- [Collecte brute du 2026-12-01](inventory/raw/gw-b856d-2026-12-01.txt)
- [Méthode d'inventaire](inventory/README.md)
- [Réseau et firewall](docs/network.md)
- [Baseline réseau du 2026-12-01](docs/network-baseline-2026-12-01.md)
- [Séquence de boot](docs/boot-flow.md)
- [Validation d'image avant publication](docs/image-validation.md)
- [Runbook](docs/runbook.md)
- [Workflow FPGA](docs/fpga-workflow.md)
- [Sécurité](docs/security.md)
- [Dépannage](docs/troubleshooting.md)
- [Incident overlayroot du 2026-12-01](docs/INCIDENT-2026-12-01-overlayroot.md)
- [Décisions (ADR)](docs/adr/)

## Licence

MIT — voir [LICENSE](LICENSE).

## Carte des dépôts

Ce dépôt ne contient que ce qui est **spécifique au banc** (matériel, réseau, BIOS, JTAG, images,
PXE/NFS). Les autres sujets vivent dans leurs dépôts :

| Sujet | Dépôt | Contenu |
|---|---|---|
| **Ce banc** (rig GW-B856D, PXE/NFS, BIOS, réseau, JTAG) | `equipment-rig` (ce dépôt) | `ansible/`, `docs/`, `scripts/`, captures BIOS |
| **Cartes FPGA** (Stratix V Storey Peak, designs, build, programmation) | [`FPGA-Stratix-V`](../FPGA-Stratix-V/README.md) — dépôt local, pas de remote public | RTL, Qsys, `build_*.sh`, 2ᵉ HIP, SVF, `safe_idle/`, `docs/inventaire-cartes.md`, LED de lien |
| **Drave** (modèle natif, bancs, résultats, théorie) | [`Qtrinet`](https://github.com/stephanedenis/drave) | `docs/`, `reports/`, `journal/`, `tools/` |
| **Capture de menus BIOS** (outil générique VGA-USB + OCR) | [`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture) | `bios_capture.py`, `bios_view.py` |

Règles de partage : un **design FPGA** ou une **procédure de programmation** va dans `FPGA-Stratix-V` ;
un **résultat de modèle** va dans `Qtrinet` ; un **outil de capture réutilisable** va dans
`bios-menu-capture` ; ce dépôt référence et ne duplique pas.
