# Baseline réseau — 2026-12-01

> Mesures réalisées depuis Hauru sur le segment lab `10.42.0.0/24`, avec le
> GW-B856D (`gw-b856d`, `10.42.0.21`) en fonctionnement sur l'**image stable
> en racine NFS lecture seule** (voir
> [l'incident overlayroot](INCIDENT-2026-12-01-overlayroot.md)).
>
> Objectif : savoir si le réseau est un goulot pour le boot PXE/TFTP/NFS et
> pour le contrôle SSH/Ansible.

## Synthèse

| Métrique | Résultat | Verdict |
|---|---|---|
| Lien Hauru `enp6s0` ↔ rig `eth0` | 1000 Mb/s full duplex, MTU 1500 | nominal |
| TCP iperf3, 1 flux | 941–945 Mb/s, 0 retransmission | ligne saturée |
| TCP iperf3, 4 flux | 941–949 Mb/s agrégés | ligne saturée |
| UDP 900 Mb/s | 900 Mb/s, **0 % perte**, jitter 0,012 ms | excellent |
| Latence ICMP | 0,195 ms moyen, 0 % perte sur 50 paquets | excellent |
| NFS écriture / lecture | 113 / 118 MB/s | ≈ 940 Mb/s |
| Lecture de la racine NFS | 117 MB/s | ≈ 936 Mb/s |
| TFTP initrd, blocs 512 | 4,8 MB/s (10,8 s pour 50 Mo) | limité par le protocole |
| TFTP initrd, blocs 1468 | 12,5 MB/s (4,2 s pour 50 Mo) | limité par le protocole |
| SSH, charge utile | 911 Mb/s | réseau non limitant |
| SSH, établissement de session | **25,3 s** | défaut logind, pas réseau |

**Conclusion : le réseau n'est pas le goulot.** Le lien fait le gigabit, sans
perte ni erreur. Les seuls ralentissements mesurés sont :

1. le **TFTP** (stop-and-wait, ~100 Mb/s au mieux) pour noyau + initrd ;
2. le **timeout de 15 s du menu iPXE**, qui pèse plus que le TFTP ;
3. les **25 s d'établissement de chaque session SSH**, dus à
   `systemd-logind` qui échoue parce que `/var/lib` est en lecture seule.

## Topologie testée

```text
Hauru
  enp0s25  192.168.1.101/24  (LAN, uplink)
  enp6s0   10.42.0.1/24      (lab, I210, 4 files, ring 256/4096)
        │
        │ câble direct / segment isolé, MTU 1500
        │
GW-B856D
  eth0     10.42.0.21/24     (RTL8168evl, 1 file, ring 256)
  racine   10.42.0.1:/srv/rig/images/trixie/rootfs  NFSv3 ro, rsize/wsize 1M
  état     10.42.0.1:/srv/rig/state/gw-b856d        NFSv3 rw
```

Image en cours d'exécution : `/etc/rig-release` → build `2026-11-28T17:13:52Z`,
git `f86407249e56`. C'est l'image stable restaurée après l'incident ; elle
n'active pas overlayroot.

## Résultats détaillés

### Lien et erreurs

| Hauru `enp6s0` | Valeur |
|---|---|
| Vitesse / duplex | 1000 Mb/s / full |
| Driver | `igb`, firmware 3.25 |
| Files / ring | 4 combinées, RX/TX 256 (max 4096) |
| Offloads | TSO/GSO/SG/checksum ON |
| RX errors/dropped/missed | 0 / 0 / 0 |
| TX errors/dropped | 0 / 12 (statique, pas d'évolution) |

| Rig `eth0` | Valeur |
|---|---|
| Vitesse / duplex | 1000 Mb/s / full |
| Driver | `r8169` 6.12.118 |
| Files / ring | 1, RX/TX 256 |
| Offloads | TSO/GSO/SG OFF, GRO ON, checksums ON |
| RX/TX errors, dropped, missed | 0 / 2 TX dropped (statique), 0 |
| EEE | enabled, inactive |
| Coalescing RX | `rx-usecs=0`, `rx-frames=1` |

Aucun compteur d'erreur CRC, collision, timeout ou dépassement de buffer n'a
bougé pendant les tests.

### TCP et UDP

```text
iperf3 TCP 1 flux, Hauru -> rig : 945 Mb/s émetteur, 941 Mb/s récepteur, 0 retr
iperf3 TCP 1 flux, rig -> Hauru : 944 Mb/s émetteur, 941 Mb/s récepteur, 0 retr
iperf3 TCP 4 flux, Hauru -> rig : 949 Mb/s SUM émetteur, 941 Mb/s récepteur, 0 retr
iperf3 UDP 900M, Hauru -> rig : 900 Mb/s, 388 550 datagrammes, 0 perdu (0 %),
                               jitter 0,012 ms
```

Le lien est saturé dès un seul flux : aucun intérêt pratique à multiplier les
flux pour le boot. Le Realtek sans TSO/GSO/SG atteint quand même la ligne ; ce
n'est pas un facteur limitant à 1 Gb/s.

### Latence, perte et MTU

```text
ping 10.42.0.21 : 50/50, 0 % perte, rtt 0,165 / 0,195 / 0,215 ms (min/avg/max)
ping box        : 0,488 / 0,552 / 0,662 ms
ping -M do -s 1472 : OK (MTU 1500 de bout en bout)
ping -M do -s 8972 : échec attendu (pas de jumbo)
```

### NFS

```text
écriture 256 MiB vers /var/lib/rig : 2,369 s -> 113 MB/s
lecture  256 MiB depuis l'état     : 2,283 s -> 118 MB/s
lecture  124 MiB depuis la racine  : 1,109 s -> 117 MB/s  (après drop_caches)
```

Les deux exports sont donc au débit de la ligne. Le montage racine utilise
`rsize=wsize=1M`, NFSv3/TCP, `hard` et `nolock` ; l'état est en `soft`. Rien à
régler côté NFS pour le boot.

### TFTP

Fichier testé : `images/trixie/initrd.img`, 52 302 699 octets, depuis le rig
vers dnsmasq sur Hauru (donc à travers le câble).

| Taille de bloc | Temps | Débit | Extrapolation initrd 50 Mo |
|---|---|---|---|
| 512 (défaut) | 10,85 s | 4,8 MB/s (38,6 Mb/s) | ~10,8 s |
| 1468 (MTU 1500) | 4,18 s | 12,5 MB/s (100,1 Mb/s) | ~4,2 s |
| 8192 | 4,56 s | 11,5 MB/s | le serveur plafonne vers 1468 |

dnsmasq 2.93 supporte l'extension `blksize` (option `--tftp-no-blocksize`
présente). iPXE demande normalement 1468 ; la valeur réellement négociée n'est
pas journalisée par dnsmasq. Même au mieux, le TFTP plafonne autour de
**100 Mb/s**, soit ~10 % du lien : c'est le seul vrai plafond réseau du boot.

### SSH

```text
ssh ... true                    : 25,279 s
128 MiB utiles, temps côté rig  : 1,178 s  -> 911 Mb/s
total observé côté Hauru        : 26,439 s
```

Un transfert de 32 MiB mesuré de bout en bout paraissait à 9–10 Mb/s : c'était
en réalité **25 s d'ouverture de session + ~0,3 s de transfert**. Le débit
utile SSH est donc lui aussi au niveau de la ligne (911 Mb/s).

Cause, relevée dans le journal du rig :

```text
systemd-logind.service: Failed to set up special execution directory in
  /var/lib: Read-only file system
pam_systemd(sshd:session): Failed to create session: Failed to activate
  service 'org.freedesktop.login1': timed out (service_start_timeout=25000ms)
```

`/var/lib` est en lecture seule parce que la racine NFS n'est **pas** recouverte
par l'overlay tmpfs (`findmnt /` → `nfs ro`). C'est l'état de l'image stable
après l'incident, pas une régression réseau. Conséquences : chaque session SSH
paie 25 s, `loginctl` est inutilisable, `agetty` échoue, et toute écriture hors
`/var/lib/rig` échoue.

### Temps de boot

```text
systemd-analyze : 4,897 s (kernel) + 2,890 s (userspace) = 7,788 s
menu iPXE       : timeout 15 000 ms
TFTP            : ~5,1 s (blocs 1468) ou ~13,3 s (blocs 512)
```

Estimation bout en bout, hors premier SSH :

| Étape | Blocs 1468 | Blocs 512 |
|---|---|---|
| DHCP + iPXE | ~1 s | ~1 s |
| Menu iPXE | 15 s | 15 s |
| TFTP noyau + initrd | ~5,1 s | ~13,3 s |
| Kernel + userspace | 7,8 s | 7,8 s |
| **Total** | **~29 s** | **~37 s** |

La documentation (`docs/boot-flow.md`) annonce ~15 s : elle ne compte pas le
timeout de 15 s du menu et suppose un TFTP plus rapide. Avec un timeout de menu
à 3 s, on descend à **~17–25 s**.

## Analyse

- **Lien, TCP, UDP, NFS, SSH utile : nominaux.** Aucun réglage réseau n'est
  nécessaire pour le boot ; le gigabit est atteint dans les deux sens.
- **TFTP est le plafond protocolaire** : ~100 Mb/s avec des blocs de 1468,
  ~39 Mb/s en 512. C'est acceptable pour 62 Mo de noyau+initrd, mais c'est le
  seul transfert qui n'utilise pas la ligne.
- **Le menu iPXE de 15 s est le premier poste de latence du boot**, devant le
  TFTP. Pour un nœud sans écran, ce délai n'apporte rien.
- **Le délai SSH de 25 s n'est pas réseau** : c'est `pam_systemd` qui attend
  logind, lequel échoue faute de `/var/lib` inscriptible. Tant que l'image
  stable en racine NFS ro est utilisée, chaque session SSH neuve coûte 25 s.
- **Le débit Realtek est suffisant** malgré TSO/GSO/SG désactivés ; inutile de
  chercher un réglage de offloads pour gagner en débit.
- **Aucune perte, aucune erreur NIC** sur l'ensemble des tests, y compris à
  900 Mb/s UDP. Le câble/segment est sain.

## Recommandations

### P0 — Rétablir une racine inscriptible (overlayroot)

C'est la correction du logind et des 25 s SSH, et le retour à l'architecture
prévue (racine éphémère). Suivre
[l'incident](INCIDENT-2026-12-01-overlayroot.md) et la
[procédure de validation](image-validation.md) : QEMU, puis boot réel avec
`break=mount`, avant `make publish`. Vérifier après boot :

```sh
findmnt -no FSTYPE /            # overlay
touch /var/lib/.wtest && rm /var/lib/.wtest
systemctl is-active systemd-logind
```

Ajouter ces trois contrôles à `scripts/doctor.sh` : actuellement `make doctor`
est vert alors que la racine est en lecture seule.

### P1 — Réduire le timeout du menu iPXE

Passer `--timeout 15000` à `3000` (ou `5000` pour garder une fenêtre de
debug) dans `pxe/menu.ipxe.in`, puis `make render`, `sudo make publish`,
reboot. Gain attendu : **10–12 s** sur chaque boot. Mettre à jour la timeline
de `docs/boot-flow.md`.

### P2 — Envisager le boot HTTP pour noyau + initrd

iPXE sait charger en HTTP ; seul le chargeur (`undionly.kpxe`) et le script
`menu.ipxe` ont besoin du TFTP. Un petit serveur HTTP sur Hauru
(`nginx`/`lighttpd`, racine `/srv/rig/tftp`) permettrait de servir noyau et
initrd à ~940 Mb/s au lieu de ~100 Mb/s, soit ~4 s gagnées. À faire seulement
si le temps de boot devient critique : le TFTP actuel reste simple et fiable.

Si le TFTP est conservé, vérifier que iPXE négocie bien `blksize=1468` (le
défaut de dnsmasq est déjà correct) et ne pas descendre en 512.

### P2 — SSH : multiplexer en attendant le correctif

En attendant l'overlayroot, `ControlMaster`/`ControlPersist` évite de payer
25 s par commande :

```sh
ssh -o ControlMaster=auto -o ControlPath=/tmp/ssh-rig-%r@%h:%p \
    -o ControlPersist=300 ...
```

`ansible/ansible.cfg` le fait déjà (persist 60 s, à porter à 300 s).
`scripts/rigctl.sh` ne le fait pas : chaque `make ssh`, `make logs`,
`make status` paie l'ouverture. À ajouter tant que logind est cassé.

### P3 — Options sans urgence

- Anneaux I210 : 256/4096, aucun drop ; passer à 4096 seulement si des drops
  apparaissent avec plusieurs nœuds.
- EEE : `enabled - inactive`, aucun impact mesuré ; ne pas y toucher.
- Offloads Realtek : laisser en l'état, la ligne est atteinte.
- Jumbo frames : inutile et risqué pour le boot, rester en MTU 1500.

## Reproductibilité

Les commandes complètes sont dans l'historique de la session. Les mesures clés
se refont avec :

```sh
# TCP/UDP
iperf3 -s -1   # sur le rig
iperf3 -c 10.42.0.21 -t 10 -P 1
iperf3 -c 10.42.0.21 -t 10 -P 4
iperf3 -c 10.42.0.21 -t 10 -u -b 900M

# NFS (depuis le rig)
dd if=/dev/zero of=/var/lib/rig/bench bs=1M count=256 conv=fsync
sync; echo 3 | sudo tee /proc/sys/vm/drop_caches
dd if=/var/lib/rig/bench of=/dev/null bs=1M count=256
rm /var/lib/rig/bench

# TFTP (depuis le rig)
curl -s -o /dev/null -w '%{speed_download} B/s\n' \
  tftp://10.42.0.1/images/trixie/initrd.img
curl -s --tftp-blksize 1468 -o /dev/null -w '%{speed_download} B/s\n' \
  tftp://10.42.0.1/images/trixie/initrd.img

# SSH utile (le temps distant exclut les 25 s de logind)
dd if=/dev/zero bs=1M count=128 status=none |
  ssh lab@10.42.0.21 'TIMEFORMAT="%R s"; time cat >/dev/null'
```

## Références

- [Incident overlayroot du 2026-12-01](INCIDENT-2026-12-01-overlayroot.md)
- [Matériel et NIC](hardware.md)
- [Réseau et firewall](network.md)
- [Séquence de boot](boot-flow.md)
