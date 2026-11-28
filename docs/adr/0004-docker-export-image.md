# ADR 0004 — Image construite par Docker, exportée en tar

- Statut : accepté
- Date : 2026-11-28
- Contexte : [`docs/architecture.md`](../architecture.md)

## Contexte

Il faut produire une rootfs Debian avec ~460 paquets, un initramfs NFS et des
clés, puis l'installer sous `/srv/rig` avec des fichiers appartenant à root.
Les contraintes :

- le build ne doit pas demander root sur Hauru ;
- l'extraction finale, elle, doit restaurer uid/gid 0 et les bits setuid ;
- le résultat doit être reproductible et inspectable.

Options :

1. **debootstrap + chroot en root** — classique, mais impose `sudo` pour tout le
   build et peut être fragile dans un conteneur non privilégié.
2. **mmdebstrap en user namespace** — séduisant, mais l'ownership reste mappé
   sur un subuid : le serveur NFS verrait des fichiers non-root, ce qui casse
   sshd (StrictModes) et les binaires setuid.
3. **Dockerfile + `docker export`** — le build tourne dans un conteneur Docker
   standard ; `docker export` produit un tar dont les entrées sont numériquement
   `0:0`, que root peut extraire proprement.

## Décision

Construire l'image avec `image/Dockerfile` (Debian slim + `packages.txt` +
overlay), puis `docker export` vers `build/images/trixie/rootfs.tar`. `make
image` ne demande pas root ; `sudo make publish` extrait le tar avec
`--numeric-owner` dans `/srv/rig/images/trixie/rootfs`.

## Conséquences

- Le build est rootless et reproductible via les couches Docker.
- L'image n'est pas un conteneur : pas de `ENTRYPOINT`, systemd est activé hors
  ligne (`systemctl --root=/ enable`).
- Les clés d'hôte SSH sont générées au build, donc différentes à chaque rebuild.
- `docker export` produit un tar de ~2,5 Go ; `publish` doit tourner en root.
- Le cache Docker (couches) vit sur Hauru ; `NO_CACHE=1` force une
  reconstruction complète.
- `image/overlay/` est la source de vérité des fichiers de configuration du
  nœud ; l'Ansible playbook les redéploie pour corriger une dérive.

## Alternatives rejetées

- **debootstrap root** : build entier en root, moins pratique.
- **mmdebstrap userns** : ownership incompatible avec un export NFS root.
- **Packer/Vagrant** : surdimensionné pour une seule image Debian.

## Références

- `image/Dockerfile`
- `scripts/build-image.sh`, `scripts/publish-image.sh`
