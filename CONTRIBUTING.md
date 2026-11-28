# Contribuer

## Avant de committer

```sh
make lint        # shellcheck + yamllint + ansible-lint
make check       # lint + make doctor (si Hauru est configuré)
```

Sans Docker ni outils locaux, `make lint` saute les étapes manquantes ; la CI
GitHub exécute l'ensemble.

## Règles

- **Pas de secrets** : `secrets/`, `config/rig.local.env`, `power/hook`,
  licences constructeurs, clés privées. Le `.gitignore` les couvre ; vérifier
  `git status` avant de pousser.
- **Pas d'artefacts** : `build/`, images, bitstreams, VCD, `rootfs.tar`.
- **La source de vérité est `image/`** pour tout ce qui doit survivre à un
  reboot du nœud. Un changement fait à la main via SSH disparaît : le porter
  dans `image/overlay/`, `image/packages.txt` ou le Dockerfile.
- **Une valeur, un endroit** : tout ce qui est paramétrable va dans
  `config/rig.env` et est rendu par `make render`. Ne pas dupliquer une IP ou un
  chemin dans un script.
- **Français** pour la documentation et les commentaires de configuration ;
  anglais accepté pour les identifiants et les messages destinés aux outils.

## Modifier l'image

1. éditer `image/packages.txt` / `image/overlay/…` / `image/Dockerfile` ;
2. `make image` (sans root) ;
3. vérifier avec `docker run --rm equipment-rig/rootfs:trixie sh -c '...'` ;
4. `sudo make publish` puis `make reboot` ;
5. si nécessaire, mettre à jour `docs/` (toolchain, sécurité, dépannage).

Les modifications de `image/overlay/etc/` sont aussi la source utilisée par les
playbooks Ansible ; garder les deux cohérents.

## Modifier le réseau

`config/rig.env` → `make render` → `sudo make setup` → `make doctor`. Un
changement de `LAB_IP` impacte le menu iPXE, `/etc/fstab` du nœud et les
exports NFS : republier l'image et rebooter le nœud.

## Ajouter une expérience au dépôt

```sh
make new NAME=mon-projet
```

Le squelette contient un design Verilog, un testbench et un `Makefile`
yosys/nextpnr. Committer les sources et les contraintes, pas `build/`.

## Commits

Style [Conventional Commits](https://www.conventionalcommits.org/) :

```
feat(pxe): ajoute un menu de secours memtest
fix(setup): ne plus déplacer l'interface qui porte la route par défaut
docs(network): clarifie le proxy-DHCP
image: met à jour Debian trixie
```

Un commit = un changement cohérent. Les messages en français ou en anglais sont
acceptés, mais rester cohérent dans une série.

## Pull requests

- décrire le test effectué (`make lint`, `make image`, `make doctor`, boot réel) ;
- joindre les logs utiles (pas de secrets) ;
- mettre à jour la documentation et les ADR si une décision change.
