# Architecture

> **État déployé au 2026-12-01** : l'image stable tourne encore en racine NFS
> **lecture seule**, overlayroot inactif ; `/var/lib` est non inscriptible et
> `systemd-logind` échoue. Le schéma et les flux ci-dessous décrivent la
> **cible**. Voir [l'incident](INCIDENT-2026-12-01-overlayroot.md) et la
> [baseline réseau](network-baseline-2026-12-01.md).

## Vue d'ensemble

```
┌─────────────────────────────── Hauru ────────────────────────────────┐
│                                                                      │
│  enp0s25 192.168.1.101 ── box 192.168.1.1 ── Internet               │
│                                                                      │
│  dnsmasq ── DHCP 10.42.0.0/24 ─┐                                     │
│           ── TFTP :69          │                                     │
│  nfs-server ── /srv/rig/images (ro) ──┐                              │
│             ── /srv/rig/state  (rw) ──┤                              │
│  firewalld ── zone trusted (enp6s0)   │                              │
│            ── NAT lab -> box          │                              │
│  docker ── build rootfs + export tar  │                              │
│  git/gh ── ce dépôt                   │                              │
│                                       │                              │
│  enp6s0 10.42.0.1/24 ─────────────────┼──────────────────────┐       │
└───────────────────────────────────────┼──────────────────────┼───────┘
                                        │                      │
                                 segment isolé                 │
                                        │                      │
                              ┌─────────┴──────────┐           │
                              │      GW-B856D      │           │
                              │  PXE/iPXE, NFS root│           │
                              │  overlay tmpfs     │           │
                              │  SSH, Ansible      │           │
                              └────────────────────┘           │
```

Le segment `10.42.0.0/24` ne transporte que le trafic du lab. Il n'y a **pas de
DHCP concurrent** : la box ne voit pas ce segment, et dnsmasq n'écoute que sur
`enp6s0`. C'est la décision structurante du projet ([ADR 0002](adr/0002-dedicated-lab-nic.md)).

## Composants

### Hauru — serveur de démarrage et de contrôle

| Service | Rôle | Configuration |
|---|---|---|
| dnsmasq | DHCP, TFTP, DNS du segment, réservation MAC | `pxe/dnsmasq.conf.in` → `/etc/dnsmasq.d/rig.conf` |
| nfs-server | exporte l'image (ro) et l'état (rw) | `pxe/exports.in` → `/etc/exports.d/rig.exports` |
| iPXE / PXELINUX | chargeur réseau, menu de boot | `pxe/menu.ipxe.in`, `pxe/pxelinux.cfg.default.in` |
| firewalld | zone `trusted` pour le lab, NAT vers la box | `scripts/setup-host.sh` |
| Docker | construit la rootfs sans privilèges | `image/Dockerfile` |
| SSH / Ansible | contrôle et vérification | `scripts/rigctl.sh`, `ansible/` |

Hauru conserve **tout l'état** : image, noyau, baux, exports, sources des
expériences. Le rig peut être réinstallé ou remplacé sans perte.

### GW-B856D — nœud jetable

| Couche | Mécanisme |
|---|---|
| firmware | PXE du BIOS (legacy) ou UEFI ; charge iPXE |
| chargeur | `undionly.kpxe` (BIOS) ou `ipxe.efi` (UEFI), script `menu.ipxe` |
| noyau | `vmlinuz` + `initrd.img` servis en TFTP |
| racine | NFSv3 `ro` depuis `/srv/rig/images/trixie/rootfs` |
| écriture | overlayfs, upper = tmpfs (RAM) |
| réseau | systemd-networkd, DHCP sur `eth0` (`net.ifnames=0`) |
| accès | sshd, clé ed25519, utilisateur `lab` (uid 1100) |
| persistance | `/var/lib/rig` monté en NFS rw |

### GitHub

Le dépôt privé `stephanedenis/equipment-rig` contient les templates, scripts,
playbooks et cette documentation. Il ne contient **jamais** la clé privée, la
rootfs, les secrets de la prise pilotée ou un fichier `config/rig.local.env`.

## Flux

### 1. Build de l'image

```
config/rig.env ──> make render ──> build/{pxe,tftp,ansible}
                                      │
image/Dockerfile + image/overlay ─────┴──> docker build
                                             │
                                      docker export
                                             │
                                build/images/trixie/{rootfs.tar,boot/}
                                             │
                          sudo make publish ─┴──> /srv/rig/images + /srv/rig/tftp
```

Le build tourne sans root : Docker produit un tar dont les entrées appartiennent
à uid 0, et seul `make publish` (root) restaure cette propriété sur Hauru. Voir
[ADR 0004](adr/0004-docker-export-image.md).

### 2. Démarrage

```
rig: PXE DHCPDISCOVER
  -> dnsmasq: IP + next-server + filename (undionly.kpxe / ipxe.efi)
  -> TFTP: iPXE
  -> iPXE: DHCP (user-class iPXE)
  -> dnsmasq: filename=menu.ipxe
  -> TFTP: menu.ipxe, vmlinuz, initrd.img
  -> noyau: ip=dhcp, nfsroot=10.42.0.1:/srv/rig/images/trixie/rootfs
  -> initramfs: monte la racine NFS en ro
  -> overlayroot: tmpfs en upper
  -> systemd: réseau, sshd, zram, montage /var/lib/rig
```

Détail de chaque étape : [`boot-flow.md`](boot-flow.md).

### 3. Contrôle

```
Hauru ── ssh lab@gw-b856d.lab.rig ──> rig
      ── ansible-playbook ───────────> vérification/correction
      ── make logs ──────────────────> journal du boot
      ── power/hook ─────────────────> prise pilotée (optionnel)
```

### 4. Persistance

```
rig /var/lib/rig  <── NFS rw ──>  Hauru /srv/rig/state/gw-b856d
                                    ├── work/       sources, builds
                                    ├── artifacts/  bitstreams, mesures
                                    ├── tools/      Vivado, Quartus, Gowin
                                    └── logs/       journaux à conserver
```

## Budget mémoire (8 Go)

| Consommateur | Ordre de grandeur |
|---|---|
| noyau + systemd + sshd | 300–500 Mo |
| zram (25 % de 8 Go, compressé) | jusqu'à ~2 Go de swap logique |
| overlay tmpfs (défaut ~50 % RAM) | plafond ~4 Go |
| toolchain FPGA + builds | 2–4 Go selon le projet |

Conséquence : les gros builds et les toolchains constructeurs doivent vivre
dans `/var/lib/rig/work` et `/var/lib/rig/tools`, pas dans `/root` ni `/tmp` de
l'overlay. `zram` absorbe les pics, pas les fuites.

## Domaines de panne

| Panne | Effet | Récupération |
|---|---|---|
| Hauru éteint | le rig ne démarre pas | rallumer Hauru ; le rig peut rester allumé |
| NFS indisponible après boot | `/var/lib/rig` en échec (automount), le reste tient | relancer NFS, `mount /var/lib/rig` |
| image cassée | le rig ne finit pas de booter | `make image`, `sudo make publish`, reboot |
| dnsmasq arrêté | pas de bail/PXE | `sudo systemctl restart dnsmasq` |
| MAC changée | bail dynamique, Ansible rate la cible | `make leases`, mettre à jour `RIG_MAC` |
| carte PCIe mal alimentée | instabilité, reboots | vérifier risers/PSU, tester sans carte |

## Choix de conception

- [ADR 0001 — racine NFS + overlay tmpfs](adr/0001-nfs-root-overlay.md)
- [ADR 0002 — NIC et segment dédiés](adr/0002-dedicated-lab-nic.md)
- [ADR 0003 — iPXE comme chargeur unique](adr/0003-ipxe-unified-menu.md)
- [ADR 0004 — build Docker exporté en tar](adr/0004-docker-export-image.md)
