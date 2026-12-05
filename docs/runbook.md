# Runbook

> **État déployé au 2026-12-01** : image stable en racine NFS `ro`, overlayroot
> inactif, `systemd-logind` en échec (≈25 s par session SSH). Les procédures
> ci-dessous décrivent la cible ; voir
> [l'incident](INCIDENT-2026-12-01-overlayroot.md). `make doctor` vérifie
> maintenant cet état par SSH (compter ~25 s sur l'image stable).

## 0. Prérequis

Sur Hauru :

- openSUSE Tumbleweed, accès `sudo` ;
- `docker` utilisable par l'utilisateur (groupe `docker`) ;
- `git`, `make`, `python3`, `envsubst` (paquet `gettext`) ;
- deux NIC : `enp0s25` (LAN) et `enp6s0` (lab) ;
- le câble du rig sur `enp6s0`, jamais sur le LAN.

Vérifier :

```sh
ip -brief addr
docker info >/dev/null && echo docker-ok
make doctor
```

## 1. Première installation

```sh
git clone git@github.com:stephanedenis/equipment-rig.git
cd equipment-rig

make keys       # clé SSH dédiée, publique injectée dans l'image
make render     # configs dnsmasq/exports/menu/inventaire
make image      # rootfs + noyau (Docker, sans root)
```

Si le build échoue, relancer `make image` : les couches Docker déjà construites
sont réutilisées. Pour repartir de zéro : `NO_CACHE=1 make image`.

```sh
sudo make setup     # NIC lab, dnsmasq, NFS, firewall, NAT, chargeurs
sudo make publish   # extrait la rootfs et copie noyau/initrd
make doctor
```

`setup` installe `dnsmasq`, `nfs-kernel-server`, `ipxe-bootimgs`, `syslinux`,
`tftp`. Il configure un profil NetworkManager `rig-lab` et déplace `enp6s0` sur
`10.42.0.1/24`. **Si vous êtes connecté via cette interface, la session tombe.**

## 2. BIOS du rig

Écran + clavier une fois :

1. activer le boot réseau (PXE) de la NIC intégrée ;
2. ordre : Network → USB → (pas de disque) ;
3. legacy/CSM d'abord ; UEFI seulement si nécessaire, Secure Boot désactivé ;
4. `Restore on AC Power Loss = Power On` ;
5. sauvegarder.

Checklist complète : [`hardware.md`](hardware.md).

## 3. Premier boot

Brancher le rig sur `enp6s0` (câble direct ou switch non managé), puis :

```sh
# surveiller les baux et le TFTP
watch -n 2 make leases
sudo journalctl -fu dnsmasq
```

Le menu iPXE doit apparaître après ~2 s, puis le boot Debian. Une quinzaine de
secondes plus tard :

```sh
make leases          # relever la MAC du rig
make status          # doit répondre (bail dynamique)
```

Renseigner la MAC :

```sh
# config/rig.env
RIG_MAC="aa:bb:cc:dd:ee:ff"
```

Puis :

```sh
make render
sudo make setup      # recharge dnsmasq avec la réservation
make reboot          # ou power cycle
make wait
```

Vérifier le nom :

```sh
ssh -i secrets/id_ed25519_rig lab@10.42.0.21 'hostname -f'
# gw-b856d.lab.rig
```

## 4. Exploitation courante

| Besoin | Commande |
|---|---|
| état matériel/toolchain | `make ssh CMD=rig-info` |
| shell interactif | `make ssh` |
| journal du boot | `make logs` |
| redémarrer | `make reboot` |
| attendre après reboot | `make wait` |
| provisioning/vérification | `make ansible` |
| baux DHCP | `make leases` |
| inventaire PCIe | `make slots` |
| diagnostic serveur | `make doctor` |
| power (prise pilotée) | `make power ACTION=on|off|cycle|status` |

`make ssh` utilise `build/known_hosts` et accepte une nouvelle clé d'hôte
(elle change à chaque rebuild de l'image). Sur l'image stable actuelle, chaque
session SSH paie ~25 s de timeout `pam_systemd` (voir l'incident) ; utiliser
`ControlMaster`/`ControlPersist` pour les commandes répétées.

## 5. Mettre à jour l'image

Toute modification durable passe par l'image :

1. modifier `image/packages.txt`, `image/overlay/…` ou `image/Dockerfile` ;
2. `make lint && make image` ;
3. **valider l'image** : [procédure de validation](image-validation.md). C'est
   obligatoire dès que l'initramfs, overlayroot, le noyau ou le réseau changent ;
4. sauvegarder `vmlinuz` et `initrd.img` : `publish` ne rotationne que la
   racine (`rootfs.prev`) ;
5. `sudo make publish` ;
6. `make reboot`, puis vérifier `findmnt /` et `systemctl is-active systemd-logind`.

> Ne pas publier pendant que le nœud tourne : les fichiers de sa racine NFS
> seraient remplacés sous ses pieds. Le nœud est jetable, mais un binaire
> remplacé en cours d'exécution peut provoquer des erreurs étranges. Couper le
> nœud ou accepter un reboot immédiat après publication.
>
> **Leçon de l'incident du 2026-12-01** : une image non bootée en QEMU ne doit
> pas être publiée sur le seul serveur PXE. La procédure
> [`image-validation.md`](image-validation.md) est la porte obligatoire.

`publish` conserve la version précédente dans `rootfs.prev` (rotation d'une
génération). Pour revenir en arrière :

```sh
# nœud coupé ou hors service
sudo mv /srv/rig/images/trixie/rootfs /srv/rig/images/trixie/rootfs.broken
sudo mv /srv/rig/images/trixie/rootfs.prev /srv/rig/images/trixie/rootfs
# seulement si les sauvegardes .prev existent
[ -f /srv/rig/tftp/images/trixie/vmlinuz.prev ] && \
  sudo mv /srv/rig/tftp/images/trixie/vmlinuz /srv/rig/tftp/images/trixie/vmlinuz.broken && \
  sudo mv /srv/rig/tftp/images/trixie/vmlinuz.prev /srv/rig/tftp/images/trixie/vmlinuz
[ -f /srv/rig/tftp/images/trixie/initrd.img.prev ] && \
  sudo mv /srv/rig/tftp/images/trixie/initrd.img /srv/rig/tftp/images/trixie/initrd.img.broken && \
  sudo mv /srv/rig/tftp/images/trixie/initrd.img.prev /srv/rig/tftp/images/trixie/initrd.img
sudo systemctl restart nfs-server
```

La version précédente de la racine est conservée jusqu'à la publication
suivante. Les noyau/initrd ne sont pas rotationnés automatiquement : les
sauvegarder avant publication (voir [`image-validation.md`](image-validation.md)).

## 6. Ajouter un nœud

Voir [`network.md`](network.md#ajouter-un-second-nœud). En résumé : MAC/IP
réservées, répertoire d'état propre, entrée d'inventaire. Le même menu et la
même image servent tous les nœuds.

## 7. Ajouter une carte PCIe

1. couper l'alimentation (prise + PSU) ;
2. lire [`pcie-slots.md`](pcie-slots.md) : slot, largeur attendue, NIC sur `PEG0` ;
3. pour une **Storey Peak**, vérifier que la flash porte `safe_idle` avant
   insertion ([`stratix-pcie.md`](stratix-pcie.md) et
   [`../../FPGA-Stratix-V/safe_idle/README.md`](../../FPGA-Stratix-V/safe_idle/README.md)) ;
4. installer la carte, vérifier le riser et l'alimentation auxiliaire ;
5. redémarrer, `make ssh CMD='lspci -Dnn'` ;
6. vérifier la largeur négociée : `sudo lspci -vv -s <slot> | grep LnkSta` ;
7. noter le slot dans
   [`../../FPGA-Stratix-V/docs/inventaire-cartes.md`](../../FPGA-Stratix-V/docs/inventaire-cartes.md) ;
8. tester la stabilité (`stress-ng`, charge de la carte) avant de l'intégrer.

Pas de passthrough PCIe : le Celeron G1840 n'a pas de VT-d. La carte est
utilisée par l'hôte.

## 8. Sauvegarde

À sauvegarder :

- le dépôt (GitHub privé) ;
- `secrets/id_ed25519_rig` (sinon `make keys` régénère une clé et il faut
  reconstruire l'image) ;
- `config/rig.local.env` s'il existe ;
- `/srv/rig/state/gw-b856d` (résultats, toolchains constructeurs) ;
- éventuellement `build/images/trixie/rootfs.tar` pour un rollback hors ligne.

L'image est reproductible depuis le dépôt ; inutile de la versionner.

## 9. Arrêt et redémarrage

```sh
make ssh CMD='sudo poweroff'   # arrêt propre
make power ACTION=off          # coupe la prise (si hook)
make power ACTION=on           # rallume
make wait
```

Le rig n'a pas de bouton logiciel si la prise n'est pas pilotée : prévoir un
accès physique.

## 10. Changer d'IP ou de réseau

Modifier `config/rig.env`, puis :

```sh
make render
sudo make setup
sudo make publish        # le menu iPXE et /etc/fstab changent
make reboot
```

Si l'IP de Hauru change, penser à `LAB_IP`, `RIG_IP`, `LAB_NET` et aux exports.

## 11. Remplacer Hauru

1. installer openSUSE, Docker, git, make ;
2. cloner le dépôt et restaurer `secrets/` ;
3. `make image` (ou réutiliser un tar) ;
4. `sudo make setup && sudo make publish` ;
5. rebrancher le câble lab sur la nouvelle NIC.

Le nœud ne stocke rien d'essentiel : il suffit que l'IP du serveur reste
`10.42.0.1` (ou que le menu soit régénéré).

## 12. Urgences

| Symptôme | Première action |
|---|---|
| le rig ne démarre plus | écran/série, vérifier menu iPXE ; `make doctor` |
| SSH refuse la clé | la clé d'hôte a changé : `rm build/known_hosts`, réessayer |
| NFS bloqué | `sudo systemctl restart nfs-server`, `exportfs -ra` |
| disque plein dans l'overlay | `df -h /`, nettoyer `/tmp`, rebooter |
| DNS du lab muet | `sudo systemctl restart dnsmasq`, `dig @10.42.0.1 ...` |
| plus de NAT | `sysctl net.ipv4.ip_forward`, `firewall-cmd --query-masquerade` |

Détail : [`troubleshooting.md`](troubleshooting.md).
