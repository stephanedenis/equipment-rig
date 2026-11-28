# ADR 0001 — Racine NFS en lecture seule + overlay tmpfs

- Statut : accepté
- Date : 2026-11-28
- Contexte : [`docs/architecture.md`](../architecture.md)

## Contexte

Le GW-B856D n'a pas de disque et 8 Go de RAM. Il doit démarrer sans état local,
servir de banc d'expérimentation FPGA, et pouvoir être réinitialisé sans
intervention physique. Hauru doit rester la seule source de vérité.

Options envisagées :

1. **NFS root en lecture/écriture** — simple, mais un crash ou une expérience
   destructive corrompt l'image partagée ; aucun retour arrière propre.
2. **iSCSI** — image bloc par nœud, snapshots possibles, mais configuration
   cible/iSCSI plus lourde, et un disque logique à gérer.
3. **ISO live + overlay** — pas de persistance root, mais l'ISO est figée et le
   rebuild est moins direct qu'une image Debian.
4. **NFS root ro + overlayfs tmpfs** — racine immuable, écritures en RAM,
   reboot = reset, état persistant séparé.

## Décision

NFSv3 en lecture seule pour `/`, avec `overlayroot=tmpfs` (paquet Debian
`overlayroot`). Un export NFS distinct, en écriture, est monté sur
`/var/lib/rig` pour les données à conserver.

## Conséquences

- Le nœud est **jetable** : toute modification hors `/var/lib/rig` disparaît au
  reboot. C'est la propriété recherchée pour un banc.
- L'image peut être mise à jour sans toucher aux données : `make publish` puis
  reboot.
- L'overlay consomme de la RAM (plafond ~50 %). Les builds volumineux doivent
  écrire dans `/var/lib/rig/work`.
- Les clés d'hôte SSH sont propres à chaque image (elles changent donc à
  chaque rebuild) et le `machine-id` est fixé à la publication ; les clients
  doivent accepter le changement après un rebuild (`accept-new`).
- NFSv3 requiert `no_root_squash` et `insecure` sur l'export, restreint au
  segment isolé.
- Pas de swap disque : `zram` fournit un swap compressé de secours.

## Alternatives rejetées

- **NFS rw** : risque de corruption et absence de reset.
- **iSCSI** : complexité de configuration et de sauvegarde pour un seul nœud.
- **Disque USB** : contraire à l'objectif « sans disque » et point de panne
  supplémentaire.

## Références

- `overlayroot(8)`, `overlayroot.conf(5)`
- [`docs/boot-flow.md`](../boot-flow.md)
