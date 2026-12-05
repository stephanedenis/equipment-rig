# Séquence de démarrage

> **État déployé au 2026-12-01** : la timeline ci-dessous est la **cible**.
> L'image stable actuelle n'active pas overlayroot : `/` reste en NFS `ro`.
> Mesures du 2026-12-01 : TFTP 4,8 MB/s en blocs 512, 12,5 MB/s en 1468 ;
> menu iPXE 15 s ; boot estimé **29–37 s**, pas 15 s. Voir la
> [baseline réseau](network-baseline-2026-12-01.md) et
> [l'incident](INCIDENT-2026-12-01-overlayroot.md).

## Vue chronologique

```
t=0      BIOS du GW-B856D : PXE sur la NIC, DHCPDISCOVER
t≈0,2 s  dnsmasq : DHCPOFFER 10.42.0.21 + TFTP 10.42.0.1 + filename undionly.kpxe
t≈1 s    TFTP : undionly.kpxe (iPXE BIOS) ou ipxe.efi (UEFI)
t≈2 s    iPXE : nouveau DHCP avec user-class=iPXE
         dnsmasq : filename=menu.ipxe
t≈3 s    menu iPXE, timeout 15 s, entrée « lab » par défaut
t≈4 s    TFTP : vmlinuz (~10 Mo) + initrd.img (~50 Mo)
t≈8 s    noyau : ip=dhcp, nfsroot=10.42.0.1:/srv/rig/images/trixie/rootfs
t≈10 s   initramfs : monte la racine NFS en ro, applique overlayroot=tmpfs
t≈12 s   systemd : networkd, sshd, zram, automount /var/lib/rig
t≈15 s   SSH disponible sur 10.42.0.21:22
```

Les temps dépendent du TFTP et du menu ; sur un lien gigabit direct, le TFTP
est limité par le protocole (~100 Mb/s) et le menu attend 15 s par défaut. La
mesure complète est dans la [baseline réseau](network-baseline-2026-12-01.md).

## Étape 1 — PXE du firmware

Le BIOS de la carte de minage charge l'option ROM PXE de la NIC. Celle-ci émet
un DHCPDISCOVER **sans** `user-class`.

dnsmasq répond :

| Option | Valeur |
|---|---|
| 51 (lease) | 12 h |
| 54 (server) | `10.42.0.1` |
| 3 (router) | `10.42.0.1` |
| 6 (DNS) | `10.42.0.1` |
| 15 (domain) | `lab.rig` |
| 66/67 (next-server/file) | `10.42.0.1` + chargeur |

Le choix du chargeur dépend de l'architecture annoncée :

- `client-arch = 0` (BIOS) → `undionly.kpxe` (ou `pxelinux.0` si
  `BIOS_BOOTLOADER` est modifié) ;
- `client-arch = 7/9` (UEFI x86-64) → `ipxe.efi`.

## Étape 2 — iPXE

iPXE démarre et refait un DHCP depuis sa propre pile, en annonçant
`user-class=iPXE`. Sans traitement particulier, dnsmasq renverrait encore
`undionly.kpxe` et iPXE se chargerait lui-même en boucle. C'est pourquoi :

```conf
dhcp-userclass=set:ipxe,iPXE
dhcp-boot=tag:ipxe,menu.ipxe
```

iPXE récupère alors `menu.ipxe` en TFTP. Le script est exécuté, pas chargé comme
un binaire. Le menu propose :

- **lab** — boot normal ;
- **debug** — `rd.debug break=mount` : arrêt dans l'initramfs avant le montage
  de la racine, pour inspecter le réseau ou le NFS ;
- **pxe** — recharge le menu ;
- **shell** — shell iPXE ;
- **reboot**.

Le menu est identique pour BIOS et UEFI : un seul fichier à maintenir
([ADR 0003](adr/0003-ipxe-unified-menu.md)).

## Étape 3 — Noyau et initramfs

Ligne de commande générée (voir `build/tftp/menu.ipxe`) :

```
root=/dev/nfs
nfsroot=10.42.0.1:/srv/rig/images/trixie/rootfs,v3,tcp,ro,nolock
ip=dhcp
overlayroot=tmpfs
net.ifnames=0 biosdevname=0
console=tty0 console=ttyS0,115200n8
panic=60
```

| Paramètre | Rôle |
|---|---|
| `root=/dev/nfs` | demande à l'initramfs de monter une racine NFS |
| `nfsroot=...` | serveur, export, NFSv3, TCP, lecture seule, sans lockd |
| `ip=dhcp` | configure l'interface via DHCP dans l'initramfs |
| `overlayroot=tmpfs` | active l'overlay inscriptible en RAM |
| `net.ifnames=0` | NIC nommée `eth0` (pas de nom dépendant du PCI) |
| `console=...` | écran + série 115200 pour un header éventuel |
| `panic=60` | redémarre après 60 s en cas de panique (boucle visible) |

L'initramfs est construit avec `MODULES=most` et compressé en zstd : il contient
les modules NFS, overlayfs et le pilote réseau, ce qui permet de booter même si
la NIC n'est pas compilée en dur dans le noyau.

`ip=dhcp` utilise `ipconfig` de klibc, pas `dhclient`. Le bail obtenu dans
l'initramfs est ensuite repris par systemd-networkd après `switch_root`.

## Étape 4 — Racine NFS + overlay

- La racine NFS est montée **read-only** sur `/root` par l'initramfs.
- Le hook `overlayroot` crée un tmpfs, monte l'overlay et bascule la racine
  dessus avant `switch_root`.
- L'image d'origine reste la couche basse ; les écritures vont dans le tmpfs.

Conséquences :

- `apt install`, `git clone`, `make` fonctionnent normalement ;
- rien de tout cela ne survit à un reboot ;
- les clés d'hôte SSH sont figées dans l'image (elles changent à chaque
  rebuild) et le `machine-id` est fixé à la publication ;
- le tmpfs est plafonné à environ 50 % de la RAM (4 Go). Surveiller avec
  `df -h /` et `free -h`.

La configuration est dans `image/overlay/etc/overlayroot.conf` :

```conf
overlayroot_cfgdisk="disabled"
overlayroot="tmpfs"
```

## Étape 5 — systemd

Unités activées à la construction :

| Unité | Rôle |
|---|---|
| `systemd-networkd` | DHCP sur `eth0` (fichier `10-lab.network`) |
| `ssh` | accès clé uniquement, utilisateur `lab` |
| `systemd-timesyncd` | NTP (si le NAT est actif) |
| `zramswap` | swap compressé, 25 % de la RAM |
| `serial-getty@ttyS0` | console série si un header est connecté |
| `rig-bootstrap` | écrit `/etc/hosts` et `/etc/resolv.conf` avant le réseau |

`rig-bootstrap` existe parce que Docker monte `/etc/hosts` et `/etc/resolv.conf`
en lecture seule pendant le build : ces deux fichiers sont donc écrits au
démarrage, avant `systemd-networkd` et `sshd`, à partir des valeurs gravées dans
le script. C'est sans risque puisque la racine est de toute façon éphémère.

Le montage `/var/lib/rig` est déclaré en `x-systemd.automount` dans `/etc/fstab` :
il se monte au premier accès et n'empêche pas le boot si Hauru est indisponible
(`nofail`). Il est en `soft` pour éviter qu'un serveur NFS disparu ne bloque
définitivement les processus.

## Étape 6 — Persistance

```
10.42.0.1:/srv/rig/state/gw-b856d  →  /var/lib/rig
```

Arborescence créée par `make publish` :

```
/var/lib/rig/
├── work/        sources et builds à conserver
├── artifacts/   bitstreams, mesures, résultats
├── tools/       toolchains constructeurs (xilinx/, intel/, gowin/, bin/)
└── logs/        journaux à garder
```

L'uid 1100 est utilisé des deux côtés (nœud et export) pour que `lab` puisse
écrire sans root.

## Ce qui se passe au reboot

| Élément | Reboot |
|---|---|
| paquets installés à la main | perdus |
| fichiers dans `/root`, `/tmp`, `/etc` | perdus |
| clés d'hôte SSH | inchangées (rebuild = nouveau fingerprint) |
| machine-id | fixé par `make publish` |
| `/var/lib/rig/**` | conservé |
| image NFS | inchangée (rebuild explicite) |
| bail DHCP | conservé côté dnsmasq (12 h) |

C'est volontaire : le nœud est un **banc jetable**. Pour rendre une modification
permanente, il faut la mettre dans `image/overlay/` (ou dans le Dockerfile),
rebuilder et republier.

## Journal du boot

Depuis Hauru :

```sh
make logs                 # journal du boot courant
make ssh CMD='journalctl -b -u ssh'
```

En cas d'échec avant SSH, brancher un écran ou un câble série (115200 8N1) :
le menu iPXE et l'initramfs s'affichent sur les deux consoles.

## Voir aussi

- [`bios-rig.md`](bios-rig.md) — CSM/PXE et réglages BIOS.
- [`bios/README.md`](bios/README.md) — captures des menus BIOS.
- [`bios-menu-capture`](https://github.com/stephanedenis/bios-menu-capture) — capture VGA-USB + OCR.
- [`troubleshooting.md`](troubleshooting.md) — diagnostics de boot.
