# Dépannage

## Méthode

1. `make doctor` — état du serveur et de l'image.
2. Écran ou console série sur le rig (115200 8N1) : le BIOS, iPXE et
   l'initramfs parlent avant SSH.
3. Journal dnsmasq : `sudo journalctl -fu dnsmasq`.
4. Capture réseau : `sudo tcpdump -ni enp6s0 'port 67 or port 69 or port 2049'`.
5. Entrée **debug** du menu iPXE : `rd.debug break=mount` ouvre un shell dans
   l'initramfs avant le montage NFS.

## Le rig ne tente pas le PXE

| Cause | Vérification | Correction |
|---|---|---|
| boot réseau désactivé | écran BIOS | activer l'option ROM PXE de la NIC |
| mauvais ordre de boot | BIOS | Network en premier |
| câble sur le LAN | `make leases` vide, LED | brancher sur `enp6s0` |
| NIC non détectée | pas de LED, pas de DHCP | vérifier le connecteur, tester un autre câble |
| Secure Boot | message iPXE refusé | désactiver Secure Boot ou passer en legacy |

## `PXE-E32: TFTP open timeout`

- `systemctl status dnsmasq` et `ss -lun | grep ':69'`.
- Pare-feu : `enp6s0` doit être en zone `trusted`.
- Le fichier demandé existe-t-il ? `ls -l /srv/rig/tftp/`.
- `tftp 10.42.0.1 -c get undionly.kpxe` depuis Hauru (paquet `tftp`).

## Boucle iPXE (le menu revient sans fin)

Symptôme : iPXE recharge `undionly.kpxe` au lieu de `menu.ipxe`.

- Vérifier la présence de `dhcp-userclass=set:ipxe,iPXE` et de
  `dhcp-boot=tag:ipxe,menu.ipxe` **avant** les autres `dhcp-boot`.
- `sudo journalctl -u dnsmasq | grep -i ipxe`.
- Tester le menu à la main dans le shell iPXE :
  `chain tftp://10.42.0.1/menu.ipxe`.

## `No boot filename received`

dnsmasq ne répond pas au client. Vérifier :

- l'interface : `interface=enp6s0` et l'IP `10.42.0.1` sont bien sur cette NIC ;
- `dhcp-range` couvre l'adresse demandée ;
- le client n'est pas sur un autre L2 (switch managé, VLAN).

## NFS : boot bloqué après le noyau

Symptômes : `VFS: Unable to mount root fs`, `NFS: mount timeout`, ou attente
infinie après `Mounting root filesystem`.

| Cause | Vérification | Correction |
|---|---|---|
| chemin `nfsroot` faux | `ls /srv/rig/images/trixie/rootfs` | `sudo make publish` |
| export absent | `showmount -e localhost` | `exportfs -ra`, `sudo make setup` |
| NFS bloqué | `systemctl status nfs-server` | `sudo systemctl restart nfs-server` |
| firewall | zone de `enp6s0` | `trusted` |
| version NFS | options `v3,tcp` | garder v3 pour le root |

Depuis l'initramfs (menu debug), monter à la main :

```
ip link set eth0 up
udhcpc -i eth0            # ou ip addr add ...
mount -t nfs -o vers=3,tcp,ro 10.42.0.1:/srv/rig/images/trixie/rootfs /root
```

## `overlayroot` ne s'active pas

- Vérifier la ligne de commande : `cat /proc/cmdline` doit contenir
  `overlayroot=tmpfs`.
- Vérifier `/etc/overlayroot.conf`.
- Le module `overlay` doit être dans l'initramfs ; reconstruire l'image
  (`make image`) si `MODULES=most` a été modifié.

Sans overlay, `/` est en lecture seule : sshd peut démarrer mais rien ne peut
être écrit. En particulier, `systemd-logind` ne peut pas créer son état dans
`/var/lib` et chaque session SSH attend 25 s (voir la section suivante).

## SSH lent — 25 s par session / `systemd-logind` en échec

Symptômes : `make ssh`, `make logs` ou `make status` mettent ~25 s **avant**
l'exécution de la commande ; `loginctl` répond `Connection timed out` ; le
journal du nœud contient :

```text
systemd-logind.service: Failed to set up special execution directory in
  /var/lib: Read-only file system
pam_systemd(sshd:session): Failed to create session: Failed to activate
  service 'org.freedesktop.login1': timed out (service_start_timeout=25000ms)
```

Vérifier sur le nœud :

```sh
findmnt -no FSTYPE /                 # attendu : overlay ; actuel : nfs
sudo test -w /var/lib && echo writable
systemctl is-active systemd-logind   # attendu : active
sudo journalctl -b -u systemd-logind --no-pager -n 30
```

Cause : overlayroot n'est pas actif, `/var/lib` est sur la racine NFS `ro`,
logind échoue et `pam_systemd` attend son timeout de 25 s. Ce n'est **pas** un
problème de débit réseau : la charge utile SSH mesurée est de 911 Mb/s. Voir la
[baseline réseau](network-baseline-2026-12-01.md) et
[l'incident](INCIDENT-2026-12-01-overlayroot.md).

Correctif : restaurer une image avec overlayroot validée. En attendant, utiliser
`ControlMaster`/`ControlPersist` ou `DOCTOR_REMOTE=0` pour les diagnostics.

## SSH refuse la connexion

| Symptôme | Cause | Correction |
|---|---|---|
| `Permission denied (publickey)` | clé absente de l'image | `make keys && make image && sudo make publish` |
| `Connection refused` | sshd pas démarré | `make logs` ou console ; vérifier `systemctl status ssh` |
| `Host key verification failed` | image reconstruite (nouvelle clé d'hôte) | `rm build/known_hosts` ou `make ssh` (accept-new) |
| timeout | IP différente (bail dynamique) | `make leases`, mettre à jour `RIG_MAC` |

Tester avec la clé explicitement :

```sh
ssh -v -i secrets/id_ed25519_rig -o StrictHostKeyChecking=no lab@10.42.0.21 true
```

## Le bail DHCP change à chaque boot

`RIG_MAC` est vide ou ne correspond pas à la NIC utilisée. `make leases` donne
la MAC réelle. Attention : certaines cartes ont deux NIC (une Realtek + une
Intel) ; c'est celle marquée comme interface de boot dans le BIOS qui compte.

## L'overlay est plein

`df -h /` montre un tmpfs de ~4 Go. `du -xhd1 / | sort -h` pour trouver le
coupable. Les builds doivent écrire dans `/var/lib/rig/work`, pas dans `/root`.
Redémarrer libère tout.

## Le réseau du nœud ne monte pas

La NIC apparaît-elle ? `ip link` sur la console. Si le pilote demande un
firmware, vérifier `dmesg | grep -i firmware` et que `firmware-realtek` est dans
l'image. `net.ifnames=0` doit être présent dans `/proc/cmdline` pour que
l'interface s'appelle `eth0`.

## Pas d'Internet sur le nœud (apt, git, NTP)

- `sysctl net.ipv4.ip_forward` sur Hauru ;
- `firewall-cmd --zone=public --query-masquerade` ;
- politique `rig-lab-forward` : `firewall-cmd --get-policies` ;
- DNS : `dig @10.42.0.1 deb.debian.org` depuis le nœud ;
- si `ENABLE_NAT=0`, c'est normal : l'image contient déjà les paquets.

## FPGA non détecté

```sh
lsusb
dmesg | tail -30
openFPGALoader --list-cables
ls -l /dev/bus/usb/*/*
```

- câble JTAG mal alimenté (VREF) ;
- udev : `sudo udevadm control --reload-rules && sudo udevadm trigger` ;
- l'utilisateur doit être dans `plugdev`/`dialout` (session SSH : se
  reconnecter après modification) ;
- certains câbles clone FTDI nécessitent `-c ft2232` explicite.

Pour une **Storey Peak** (Stratix V), la chaîne est celle du dépôt
`FPGA-Stratix-V` (dépôt local) : FT232H embarqué, `jtag_scan.sh`,
`jtag_read_id.sh`, `jtag_program_svf.sh`, `quartus_pgm_otma.sh`. Voir
[`stratix-pcie.md`](stratix-pcie.md) et
[`../../FPGA-Stratix-V/docs/toolchain.md`](../../FPGA-Stratix-V/docs/toolchain.md) §4.
Le port JTAG n'apparaît pas : vérifier d'abord le câble USB et la présence dans
`lsusb` (`0403:6014`), puis le slot et le BIOS ([`pcie-slots.md`](pcie-slots.md)).

## L'heure est fausse

Normal sans RTC fiable et sans NAT. `timedatectl` sur le nœud ; si le NAT est
actif, `systemctl status systemd-timesyncd`. Sinon, l'heure n'a pas d'importance
pour un build local, mais peut invalider TLS : dans ce cas, synchroniser à la
main (`sudo date -s ...`) ou activer le NAT.

## Le build Docker échoue

- `docker info` : le daemon tourne-t-il ?
- espace disque : `df -h /var/lib/docker` (le build consomme ~4 Go) ;
- réseau : `make image` télécharge 550 Mo de paquets Debian ;
- relancer avec `NO_CACHE=1 make image` après une modification de sources ;
- logs complets : la sortie de `docker build` indique l'étape fautive.

## `make publish` échoue sur les permissions

`make publish` doit tourner en root (`sudo`). Si les fichiers publiés
appartiennent à l'utilisateur courant, l'extraction a été faite sans root :
recommencer avec `sudo make publish`. Vérifier :

```sh
stat -c '%u %n' /srv/rig/images/trixie/rootfs/etc/shadow
# 0 .../etc/shadow
```

## Le nœud a booté mais Ansible échoue

- `make ansible ARGS='-vvv'` ;
- la clé privée existe (`secrets/id_ed25519_rig`) ;
- l'inventaire est rendu (`make render`) ;
- l'utilisateur `lab` a sudo NOPASSWD (image standard) ;
- l'heure du nœud n'est pas dans le futur (TLS non utilisé par SSH, mais certains
  modules apt/pip le sont).

## Collecter un diagnostic complet

```sh
make doctor
sudo journalctl -u dnsmasq -b --no-pager > /tmp/dnsmasq.log
sudo tcpdump -ni enp6s0 -c 100 'port 67 or port 69' > /tmp/pxe.pcap
make logs > /tmp/node-boot.log 2>&1 || true
```

Conserver ces fichiers avec la version de l'image (`cat /etc/rig-release`) et
la révision git (`git rev-parse HEAD`).
