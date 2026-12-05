# Réseau et firewall

> Baseline mesurée le 2026-12-01 (lien, TCP/UDP, NFS, TFTP, SSH) :
> [`network-baseline-2026-12-01.md`](network-baseline-2026-12-01.md).

## Plan d'adressage

| Rôle | Interface | Adresse | Passerelle | DHCP |
|---|---|---|---|---|
| Hauru — LAN maison | `enp0s25` (I217-LM) | `192.168.1.101/24` | `192.168.1.1` | box |
| Hauru — segment lab | `enp6s0` (I210) | `10.42.0.1/24` | aucune | dnsmasq |
| GW-B856D | NIC Realtek | `10.42.0.21/24` (réservé) | `10.42.0.1` | dnsmasq |
| Pool dynamique | — | `10.42.0.100–149` | `10.42.0.1` | dnsmasq |
| DNS du lab | — | `10.42.0.1` | — | dnsmasq |
| Domaine | — | `lab.rig` | — | dnsmasq |

Le segment est **isolé** : aucun pont vers `192.168.1.0/24`, aucun serveur DHCP
concurrent. Un câble direct entre Hauru et le rig suffit (auto-MDIX), ou un
petit switch non managé si d'autres nœuds arrivent.

## Pourquoi une NIC dédiée

La box attribue déjà des baux sur `192.168.1.0/24`. Brancher le rig sur ce
segment obligerait dnsmasq à faire du proxy-DHCP, avec des courses et des
comportements dépendants du firmware PXE. En dédiant `enp6s0` :

- dnsmasq est seul serveur DHCP sur le segment ;
- aucun risque de bail pour un autre appareil de la maison ;
- les exports NFS et le NAT sont limités à `10.42.0.0/24` ;
- le débogage est local (`tcpdump -i enp6s0`).

Voir [ADR 0002](adr/0002-dedicated-lab-nic.md).

## Configuration de l'interface

`scripts/setup-host.sh` crée un profil NetworkManager `rig-lab` :

```sh
nmcli connection add type ethernet con-name rig-lab ifname enp6s0 \
  ipv4.method manual ipv4.addresses 10.42.0.1/24 \
  ipv4.never-default yes ipv4.ignore-auto-dns yes \
  ipv6.method disabled connection.autoconnect yes
```

Le profil DHCP existant sur cette interface est passé en
`connection.autoconnect no` pour éviter qu'il reprenne la main au reboot.
`ipv4.never-default yes` garantit que le lab ne devient jamais la route par
défaut de Hauru.

> Attention : si vous administrez Hauru à travers `enp6s0`, `sudo make setup`
> coupe cette session. Utilisez `enp0s25` ou la console locale.

## dnsmasq

Fichier installé : `/etc/dnsmasq.d/rig.conf` (rendu depuis
`pxe/dnsmasq.conf.in`).

| Option | Effet |
|---|---|
| `interface=enp6s0` + `bind-dynamic` | écoute uniquement sur le lab |
| `dhcp-range=10.42.0.100,10.42.0.149,...` | pool dynamique |
| `dhcp-option=option:router,10.42.0.1` | Hauru route le lab |
| `dhcp-option=option:dns-server,10.42.0.1` | DNS local |
| `domain=lab.rig` + `expand-hosts` | `gw-b856d.lab.rig` |
| `user=dnsmasq` | abandon des privilèges après bind |
| `dhcp-leasefile=/var/lib/dnsmasq/dnsmasq.leases` | baux lisibles par l'admin |
| `enable-tftp` + `tftp-root=/srv/rig/tftp` | chargeurs et noyaux |
| `dhcp-userclass=set:ipxe,iPXE` | détecte le second DHCP d'iPXE |
| `dhcp-boot=tag:ipxe,menu.ipxe` | évite la boucle iPXE |
| `dhcp-match=...client-arch,7/9` | UEFI x86-64 |
| `dhcp-boot=undionly.kpxe` | BIOS legacy |

Le DNS du lab transfère les requêtes à l'amont configuré dans
`/etc/resolv.conf` de Hauru (`192.168.1.1`). `local-service` limite les
requêtes aux sous-réseaux directement connectés.

Avec une réservation MAC, dnsmasq ajoute aussi l'enregistrement DNS
`gw-b856d.lab.rig` :

```
dhcp-host=aa:bb:cc:dd:ee:ff,gw-b856d,10.42.0.21,12h
```

Sans `RIG_MAC`, le bail est dynamique et le nom DNS n'est pas garanti.

### Diagnostic

```sh
make leases
sudo journalctl -u dnsmasq -b --no-pager | tail -50
sudo tcpdump -ni enp6s0 'port 67 or port 69'
dig @10.42.0.1 gw-b856d.lab.rig
```

## NFS

Exports (`/etc/exports.d/rig.exports`) :

```
/srv/rig/images  10.42.0.0/24(ro,no_subtree_check,no_root_squash,async,insecure,fsid=101)
/srv/rig/state   10.42.0.0/24(rw,no_subtree_check,no_root_squash,async,insecure,fsid=102)
```

- `ro` pour l'image : le nœud ne peut pas corrompre la racine.
- `rw` uniquement pour `state/<nœud>` : le seul état persistant.
- `no_root_squash` : indispensable pour une racine NFS (le root du client doit
  lire les fichiers root de l'image). Acceptable car restreint au segment isolé.
- `insecure` : nécessaire au client NFS root (ports non réservés).
- `fsid` : évite les collisions entre deux exports du même système de fichiers.

Vérifications :

```sh
showmount -e localhost
exportfs -v
sudo systemctl status nfs-server
```

## Firewall (firewalld)

`setup-host.sh` applique :

1. `enp6s0` dans la zone **trusted** — aucune filtration sur un segment
   physiquement isolé, et NFS/TFTP/DHCP fonctionnent sans règles par service.
2. `masquerade` sur la zone de l'uplink (`public`), pour le NAT du lab.
3. Une politique `rig-lab-forward` (ingress `trusted`, egress `public`,
   target `ACCEPT`) pour autoriser explicitement le forwarding.
4. `net.ipv4.ip_forward=1` dans `/etc/sysctl.d/90-rig-lab.conf`.

Vérifications :

```sh
firewall-cmd --get-zone-of-interface=enp6s0
firewall-cmd --zone=trusted --list-all
firewall-cmd --zone=public --query-masquerade
sysctl net.ipv4.ip_forward
```

Le NAT n'est pas vital au démarrage : l'image contient déjà les paquets et le
nœud peut vivre hors ligne. Il sert à `apt`, `pip`, `git` et NTP. Pour le
désactiver : `ENABLE_NAT="0"`, puis `sudo make setup`.

## IPv6

Désactivé sur `enp6s0` (`ENABLE_IPV6_LAB="0"`) pour éviter les route
advertisements surprises et simplifier le DHCP. Le LAN de Hauru garde son
IPv6 éventuel.

## MTU

1500 partout. Pas de jumbo frames : le trafic NFS root et TFTP n'en a pas
besoin, et un mauvais réglage casserait le boot.

## Variante sans NIC dédiée (proxy-DHCP)

Si Hauru ne peut pas consacrer une interface au lab, dnsmasq peut répondre en
proxy sur le LAN existant, sans distribuer d'adresses :

```conf
port=0                      # pas de DNS local
dhcp-range=192.168.1.0,proxy
pxe-service=x86PC,"PXE",undionly.kpxe
```

Limites : la box doit laisser passer le DHCP ; le rig partage le segment
maison ; les exports NFS doivent viser `192.168.1.0/24` ; le NAT n'a plus de
sens. Cette variante n'est pas générée par ce dépôt — c'est un dépannage, pas
la cible.

## Ajouter un second nœud

1. Choisir une IP dans `10.42.0.0/24` (hors pool), par ex. `10.42.0.22`.
2. Ajouter une réservation MAC dans un fichier local de dnsmasq (ou étendre le
   template).
3. Créer `/srv/rig/state/<nom>` avec l'uid 1100.
4. Dupliquer l'hôte dans l'inventaire Ansible (`ansible/inventory/hosts.yml.in`).
5. Le même menu iPXE et la même image servent les deux nœuds ; l'état est
   séparé par répertoire.

Un vrai multi-nœuds demandera de rendre l'inventaire et les réservations
paramétrables par une liste (`NODES`), plutôt qu'un seul `RIG_*`. C'est une
évolution naturelle du dépôt, pas encore implémentée.

## Voir aussi

- [`pcie-slots.md`](pcie-slots.md) — la NIC Realtek est sur `PEG0` (`J6B2`), en x1 ; c'est le seul lien réseau du rig.
- [`stratix-pcie.md`](stratix-pcie.md) — déplacer la NIC vers un slot PCH x1 pour libérer `PEG0`.
- [`hardware.md`](hardware.md) — inventaire matériel et topologie PCIe.
