# Incident 2026-12-01 — boucle de boot de l'image overlayroot

## Symptôme

Après publication d'une image ajoutant :

- `overlay` chargé tôt dans l'initramfs ;
- un correctif de course dans `search_fs_driver` ;
- un tmpfs de travail de 2 Go sur `/var/lib/rig/work` ;
- un plafond de 1 Go pour `/tmp` ;

le rig GW-B856D est entré dans une **boucle de redémarrage PXE**. L'ancienne
image, elle, bootait jusqu'au login `gw-b856d login:`.

## Cause probable

La nouvelle image n'a **pas été validée en QEMU avant publication**. Le test
QEMU a échoué avant l'overlay (export NFS de test refusé en `Permission
denied`), donc le correctif `overlayroot` et/ou la ligne fstab du tmpfs n'ont
jamais été exercés.

Le correctif `search_fs_driver` accepte désormais un module présent dans
`/sys/module/$m` même si `/proc/filesystems` ne le liste pas encore. Si le
montage overlay échoue ensuite, `overlayroot` appelle `panic`, et `panic=60`
provoque le rebouclage.

## Retour arrière effectué

- ancien `vmlinuz` restauré : `/srv/rig/tftp/images/trixie/vmlinuz` ;
- ancien `initrd.img` restauré : `…/initrd.img` ;
- ancienne racine restaurée : `/srv/rig/images/trixie/rootfs` ;
- nouvelle racine conservée pour debug :
  `/srv/rig/images/trixie/rootfs.new-20261201` ;
- autologin console temporaire retiré ;
- export NFS de test supprimé.

## État au 2026-12-01

- le rig tourne sur l'**ancienne image** (racine NFS en lecture seule) ;
- SSH fonctionne (`make ssh CMD='echo OK; hostname; uptime'`), mais chaque
  session paie ~25 s de timeout `pam_systemd`/logind (mesuré dans la
  [baseline réseau](network-baseline-2026-12-01.md)) ;
- un tmpfs de **2 Go** a été monté à chaud sur `/var/lib/rig/work` pour test ;
  il disparaîtra au reboot ;
- 7,5 Go de RAM libres, 1,9 Go de zram.

## Travail en cours

Les changements image sont conservés sur les branches de travail suivantes
(état au 2026-12-02, **aucune n'est validée**) :

```text
wip/overlayroot-tmpfs  f57b2a7  première version overlayroot + tmpfs
wip/overlayroot-v2     fc04e4e  fournit mount/umount util-linux
test/overlayroot-9p    87af70c  test local 9p (non poussé)
```

`main` a été remis sur l'image stable (revert `789e310`) pour qu'un
`make image` / `make publish` ne reproduise pas la boucle par accident.
La [baseline réseau](network-baseline-2026-12-01.md) a confirmé depuis que
l'image stable en racine `ro` fait échouer logind et ajoute 25 s par session
SSH.

## Prochaines étapes

1. Corriger le test QEMU : export NFS dédié accessible à `10.0.2.0/24` ou
   racine bloc (`mke2fs -d`). Procédure :
   [`image-validation.md`](image-validation.md).
2. Valider l'overlayroot et le tmpfs de travail dans QEMU.
3. Tester un boot réel avec `break=mount` / journal
   `/run/initramfs/overlayroot.log`.
4. Merger `wip/overlayroot-tmpfs` seulement après validation.
5. Ne jamais remplacer la racine NFS d'un nœud allumé : rebooter juste après
   `make publish`.

## Leçon

Une image non bootée en QEMU ne doit pas être publiée sur le seul serveur PXE
du lab. Le rollback doit inclure **kernel + initrd + rootfs**, pas seulement la
racine.
