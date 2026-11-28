# Sécurité

## Modèle de menace

Le banc est un **segment physiquement isolé** entre Hauru et le GW-B856D. Il
n'est pas exposé à Internet et ne partage pas le LAN maison. Les menaces
réalistes sont :

| Menace | Probabilité | Impact |
|---|---|---|
| erreur de configuration qui branche le lab sur le LAN | moyenne | fuite de services, DHCP concurrent |
| accès physique au rig ou au câble | moyenne | accès root, vol de matériel |
| image ou outil compromis (dépôt, pip, bitstream) | faible | exécution sur le nœud |
| clé SSH privée copiée/divulguée | faible | accès au nœud |
| outil constructeur ou licence fuité dans git | moyenne | fuite de secrets |
| perte du nœud (pas de disque) | élevée | aucune donnée critique |

Le nœud est **jetable** : une compromission de la racine disparaît au reboot.
Ce qui compte est le segment, l'image et le partage persistant.

## Contrôles en place

- **SSH clé uniquement**, root interdit, `AllowUsers lab`, pas de mot de passe,
  pas de forwarding d'agent.
- **Clé dédiée** `secrets/id_ed25519_rig`, privée hors git, publique seule dans
  l'image.
- **sudo sans mot de passe** pour `lab` : choix assumé pour un nœud
  mono-utilisateur, isolé et réinitialisable. Ne pas réutiliser cette image sur
  un réseau partagé.
- **Exports NFS restreints** à `10.42.0.0/24`, en lecture seule pour l'image,
  écriture limitée à `state/<nœud>`.
- **firewalld** : `enp6s0` en zone `trusted` (segment isolé), NAT explicite vers
  l'uplink, aucune redirection de port entrante.
- **Pas de service exposé sur le LAN** : dnsmasq, TFTP, NFS et le nœud
  n'écoutent que sur le segment lab.
- **Mises à jour par rebuild** : l'image est reconstruite depuis Debian à jour,
  puis republiée. Pas de `unattended-upgrades` sur un nœud sans disque.
- **Microcode Intel** et firmware Realtek inclus dans l'image.
- **Dépôt GitHub privé**, sans secrets.

## Risques acceptés

| Risque | Justification | Atténuation |
|---|---|---|
| `no_root_squash` sur les exports | nécessaire à une racine NFS | exports limités au /24 isolé |
| NFS sans authentification forte (AUTH_SYS) | simplicité, réseau dédié | segment non routé, pas d'accès distant |
| sudo NOPASSWD | automatisation et expérimentation | nœud jetable, clé SSH unique |
| pas de chiffrement du trafic lab | réseau local dédié | ne pas y faire transiter de secrets durables |
| clés d'hôte SSH propres à chaque image | racine éphémère, pas de secrets à gérer | `make ssh` accepte la nouvelle clé ; Ansible ne pinne pas |
| pas de sauvegarde du nœud | aucun état local utile | tout l'état est sur Hauru |

## Ce qui ne doit jamais entrer dans git

- `secrets/` (clé privée) ;
- `config/rig.local.env` (surcharges locales) ;
- `power/hook` (URL/credentials de la prise) ;
- licences Vivado/Quartus, fichiers `.lic` ;
- bitstreams propriétaires ou données de recherche sensibles ;
- `image/keys/authorized_keys` (généré).

Le `.gitignore` couvre ces chemins. Vérifier avant commit :

```sh
git status --short
git diff --cached
git secrets --scan        # si installé
```

GitHub active le secret scanning sur les dépôts privés selon le plan ; ne pas
compter dessus comme unique barrière.

## Rotation de clé

```sh
rm secrets/id_ed25519_rig secrets/id_ed25519_rig.pub
make keys
make image
sudo make publish
make reboot
```

L'ancienne clé reste valide tant que l'ancienne image est servie : publier et
redémarrer immédiatement. Si le nœud est compromis, considérer la clé comme
brûlée et la remplacer.

## Accès distant

Le lab n'est pas routé depuis le LAN : pour administrer Hauru à distance,
utiliser un VPN (WireGuard) sur Hauru, jamais une redirection de port vers le
segment lab. Ne pas exposer dnsmasq, TFTP ou NFS au-delà de `10.42.0.0/24`.

## Durcissement optionnel

- Passer le segment lab sur un VLAN dédié du switch.
- Ajouter un `nftables` sur le nœud (mais il est réinitialisé au reboot : le
  mettre dans l'image).
- Épingler les clés d'hôte SSH en les stockant dans `/var/lib/rig` et en
  configurant `sshd` pour les y lire.
- Signer les images (cosign) et vérifier avant `publish`.
- Journalisation centralisée vers Hauru (`systemd-journal-remote`) pour garder
  les logs après reboot.

## Checklist avant d'exposer le banc

- [ ] le câble lab n'est pas branché sur le LAN ;
- [ ] `firewall-cmd --get-zone-of-interface=enp6s0` renvoie `trusted` ;
- [ ] aucun forwarding entrant vers `10.42.0.0/24` ;
- [ ] `RIG_MAC` renseigné et bail fixe ;
- [ ] clé SSH privée en `0600`, jamais copiée dans le dépôt ;
- [ ] image reconstruite après les dernières mises à jour Debian ;
- [ ] `make doctor` sans échec.
