# Valider une image avant publication

> **Porte obligatoire.** Une image non bootée en QEMU ne doit pas être publiée
> sur le seul serveur PXE du lab. C'est la leçon de
> [l'incident overlayroot du 2026-12-01](INCIDENT-2026-12-01-overlayroot.md).
> Cette procédure est référencée par le [runbook](runbook.md).

## Pourquoi

`make publish` remplace la racine NFS et les fichiers TFTP du nœud. Si
l'initramfs, overlayroot, le noyau ou le réseau du nœud sont cassés, le rig
entre dans une boucle PXE et il faut intervenir physiquement. Le test QEMU
attrape la majorité des régressions (overlay, logind, réseau, sshd) avant de
toucher la production.

Ce test **ne remplace pas** un boot réel : il ne valide ni le BIOS, ni la NIC
Realtek, ni le menu iPXE. Il faut les deux.

## Prérequis

- Hauru avec `qemu-system-x86_64`, `e2fsprogs`, `nfs-kernel-server` ;
- image construite dans `build/images/trixie/` ;
- accès root pour l'export NFS de test ;
- environ 2,5 Go libres pour la copie de test.

## Checklist

- [ ] `make lint` et `make image` passent ;
- [ ] QEMU démarre sur le noyau + initrd de l'image ;
- [ ] dans QEMU : `/` est `overlay`, `/var/lib` est inscriptible ;
- [ ] dans QEMU : `systemd-logind` est `active` (sinon +25 s par SSH) ;
- [ ] dans QEMU : SSH par clé fonctionne, `rig-info` répond ;
- [ ] QEMU PASS ;
- [ ] rollback prêt : `rootfs.prev` **et** `vmlinuz.prev` / `initrd.img.prev` ;
- [ ] boot réel après publication : menu debug, `overlayroot.log` sans erreur ;
- [ ] boot réel : `findmnt`, `test -w /var/lib`, `logind` OK (sinon rollback).

## 1. Construire et identifier l'image

```sh
make lint
make image
cat build/images/trixie/build-info.txt
sha256sum build/images/trixie/rootfs.tar | tee /tmp/rig-rootfs.sha256
```

Noter le `git_sha`, le noyau et le hash. Ils iront dans le compte rendu de
validation.

## 2. Test QEMU avec racine NFS

### 2.1 Export de test pour le réseau QEMU

QEMU user-mode place l'invité sur `10.0.2.0/24` (passerelle `10.0.2.2`). Il
faut un export NFS visible depuis ce réseau, distinct de l'export de
production.

```sh
sudo install -d /srv/rig/test/trixie/rootfs
sudo tar -xpf build/images/trixie/rootfs.tar \
  -C /srv/rig/test/trixie/rootfs --numeric-owner

sudo tee /etc/exports.d/rig-test.exports >/dev/null <<'EOF'
/srv/rig/test  10.0.2.0/24(ro,no_subtree_check,no_root_squash,insecure,fsid=201)
EOF
sudo exportfs -ra

# firewalld : autoriser temporairement le réseau QEMU
sudo firewall-cmd --zone=trusted --add-source=10.0.2.0/24
```

Si l'export est refusé (`Permission denied` dans l'initramfs), vérifier
`showmount -e localhost`, l'adresse source vue par nfsd et la zone firewalld.

### 2.2 Démarrer QEMU

```sh
timeout 180 qemu-system-x86_64 \
  -m 2048 -smp 2 -no-reboot \
  -kernel build/images/trixie/boot/vmlinuz \
  -initrd build/images/trixie/boot/initrd.img \
  -append "root=/dev/nfs nfsroot=10.0.2.2:/srv/rig/test/trixie/rootfs,v3,tcp,ro ip=dhcp overlayroot=tmpfs net.ifnames=0 console=ttyS0 panic=1" \
  -netdev user,id=n0,hostfwd=tcp::2222-:22 \
  -device e1000,netdev=n0 \
  -nographic 2>&1 | tee /tmp/rig-qemu.log
```

`hostfwd` expose le SSH de l'invité sur `127.0.0.1:2222`. Le mot de passe est
verrouillé : la connexion se fait avec la clé du lab.

### 2.3 Contrôles dans l'invité

Dans un second terminal, pendant que QEMU tourne :

```sh
SSH="ssh -p 2222 -i secrets/id_ed25519_rig \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -o ConnectTimeout=5 lab@127.0.0.1"

$SSH 'findmnt -no FSTYPE /'                 # attendu : overlay
$SSH 'sudo -n test -w /var/lib && echo writable'
$SSH 'systemctl is-active systemd-logind'   # attendu : active
$SSH 'rig-info | head -20'
```

Les trois premiers contrôles sont **bloquants**. Si `/` est `nfs` ou si
`/var/lib` est en lecture seule, l'image reproduit l'incident : ne pas publier.

### 2.4 Nettoyage

```sh
sudo rm -f /etc/exports.d/rig-test.exports
sudo exportfs -ra
sudo firewall-cmd --zone=trusted --remove-source=10.0.2.0/24
sudo rm -rf /srv/rig/test
```

## 3. Boot réel avec le menu debug

1. Sauvegarder **kernel + initrd + racine** avant toute publication :

```sh
sudo cp -a /srv/rig/tftp/images/trixie/vmlinuz    /srv/rig/tftp/images/trixie/vmlinuz.prev
sudo cp -a /srv/rig/tftp/images/trixie/initrd.img /srv/rig/tftp/images/trixie/initrd.img.prev
```

2. Publier sur un nœud **arrêté** : `sudo make publish`, puis démarrer.
3. Dans le menu iPXE, choisir **debug** (`rd.debug break=mount`).

> Le boot réel ne peut se faire qu'après publication. Il valide le PXE/BIOS et
> la NIC ; le QEMU a déjà validé l'overlay et logind. En cas d'échec réel,
> rollback immédiat (section 4).
4. Dans l'initramfs, consulter :

```sh
cat /run/initramfs/overlayroot.log
mount | grep overlay
```

5. Quitter l'initramfs (`exit`) pour poursuivre le boot.
6. Vérifier depuis Hauru :

```sh
make wait
make ssh CMD='findmnt -no FSTYPE /; sudo -n test -w /var/lib && echo writable; systemctl is-active systemd-logind'
```

Le résultat doit être `overlay`, `writable`, `active`. Sur l'image stable
actuelle, on obtient `nfs` et `failed` : c'est le défaut à corriger, pas une
validation réussie.

## 4. Publication et retour arrière

Si et seulement si le QEMU et le boot réel passent :

```sh
sudo make publish
make reboot          # ou power cycle
make wait
make check           # lint + doctor (le doctor SSH prend ~25 s sur l'image stable)
```

Rollback complet (racine **et** noyau/initrd) :

```sh
# nœud arrêté
sudo mv /srv/rig/images/trixie/rootfs         /srv/rig/images/trixie/rootfs.broken
sudo mv /srv/rig/images/trixie/rootfs.prev    /srv/rig/images/trixie/rootfs
sudo mv /srv/rig/tftp/images/trixie/vmlinuz   /srv/rig/tftp/images/trixie/vmlinuz.broken
sudo mv /srv/rig/tftp/images/trixie/vmlinuz.prev /srv/rig/tftp/images/trixie/vmlinuz
sudo mv /srv/rig/tftp/images/trixie/initrd.img /srv/rig/tftp/images/trixie/initrd.img.broken
sudo mv /srv/rig/tftp/images/trixie/initrd.img.prev /srv/rig/tftp/images/trixie/initrd.img
sudo systemctl restart nfs-server
```

`make publish` ne rotationne que `rootfs.prev` ; la sauvegarde de `vmlinuz` et
`initrd.img` est manuelle. C'est la leçon de l'incident : le rollback doit
inclure les trois.

## Compte rendu minimal

À conserver dans l'issue/commit de publication :

```text
image git_sha    :
kernel           :
rootfs sha256    :
QEMU             : PASS/FAIL  (date, hôte)
  root fstype    :
  /var/lib       :
  logind         :
boot réel        : PASS/FAIL
  menu debug     :
  overlayroot.log:
rollback prêt    : rootfs.prev / vmlinuz.prev / initrd.img.prev  oui/non
```

## Pièges connus

- QEMU user-mode ne voit pas `10.42.0.0/24` : utiliser un export de test
  `10.0.2.0/24`, jamais l'export de production.
- `panic=60` masque une boucle ; utiliser `panic=1` + `-no-reboot` en test.
- Le test QEMU ne valide pas le PXE Realtek ni le BIOS de la carte de minage :
  un boot réel reste obligatoire.
- L'image stable actuelle échoue volontairement aux contrôles overlay/logind :
  c'est l'état de rollback, pas une base de validation.
