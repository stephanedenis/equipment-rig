# ADR 0002 — NIC et segment réseau dédiés au lab

- Statut : accepté
- Date : 2026-11-28
- Contexte : [`docs/network.md`](../network.md)

## Contexte

Hauru a deux NIC **intégrées** : `enp0s25` (I217-LM, « Integrated NIC », LAN maison) et `enp6s0` (I210, « Integrated NIC 2 », segment lab).
La box `192.168.1.1` fait déjà du DHCP sur le LAN. Le rig doit démarrer en PXE
et consommer du TFTP/NFS, sans perturber la maison.

Options :

1. **Tout sur le LAN** avec proxy-DHCP dnsmasq — pas de câble supplémentaire,
   mais dépend du firmware PXE, du filtrage de la box, et expose NFS/TFTP au
   LAN.
2. **VLAN dédié** — propre, mais impose un switch managé et une configuration
   VLAN sur Hauru.
3. **NIC dédiée + segment isolé** — un câble, aucun DHCP concurrent, exports
   limités au /24.

## Décision

Dédier `enp6s0` à `10.42.0.1/24`, sans route par défaut. dnsmasq, TFTP, NFS et
le nœud vivent uniquement sur ce segment. Le NAT vers la box est optionnel
(`ENABLE_NAT`), via firewalld.

## Conséquences

- Aucun risque de bail DHCP pour un appareil de la maison.
- NFS/TFTP ne sont pas exposés au LAN.
- Un câble direct suffit (auto-MDIX) ; un switch non managé permet d'ajouter des
  nœuds.
- `sudo make setup` coupe brièvement `enp6s0` : ne pas l'administrer par cette
  interface.
- Le rig n'a pas d'accès Internet direct ; le NAT de Hauru le fournit, ou
  l'image contient déjà les paquets.
- Le nom `10.42.0.1` est codé dans le menu iPXE et `/etc/fstab`. Changer
  d'adresse impose `make render && sudo make publish`.

## Alternatives rejetées

- **Proxy-DHCP** : dépendant du firmware, plus difficile à déboguer, expose le
  segment.
- **VLAN** : surdimensionné pour deux machines, et nécessite du matériel
  managé.

## Références

- [`docs/network.md`](../network.md)
- [`pcie-slots.md`](../pcie-slots.md) — la NIC est sur `PEG0`/`J6B2`, en x1.
- [`stratix-pcie.md`](../stratix-pcie.md) — déplacer la NIC pour libérer `PEG0`.
- `scripts/setup-host.sh`
