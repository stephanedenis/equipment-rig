# ADR 0003 — iPXE comme chargeur unique

- Statut : accepté
- Date : 2026-11-28
- Contexte : [`docs/boot-flow.md`](../boot-flow.md)

## Contexte

Le BIOS d'une carte de minage est ancien. Le PXE intégré (Realtek) est
irrégulier : certains ROM ne gèrent que TFTP, d'autres ont des timeouts, et
l'UEFI est souvent absent ou bridé. Il faut un chemin de boot fiable, testable,
et un seul menu à maintenir.

Options :

1. **PXELINUX seul** — éprouvé en BIOS, mais pas d'UEFI sans `syslinux.efi`, et
   les menus/chaînages sont limités.
2. **GRUB + PXE** — puissant, mais lourd à configurer et à déboguer en TFTP.
3. **iPXE en premier étage** — `undionly.kpxe` (BIOS) ou `ipxe.efi` (UEFI),
   puis un script `menu.ipxe` unique ; charge noyau et initrd en TFTP, avec un
   shell de secours.

## Décision

dnsmasq sert `undionly.kpxe` aux clients BIOS et `ipxe.efi` aux clients UEFI.
iPXE refait un DHCP avec `user-class=iPXE` ; dnsmasq répond alors `menu.ipxe`.
Le menu (un seul fichier) charge `vmlinuz` et `initrd.img` et propose un mode
debug (`rd.debug break=mount`).

PXELINUX reste présent en secours : `BIOS_BOOTLOADER="pxelinux.0"` et
`build/tftp/pxelinux.cfg/default`.

## Conséquences

- Un menu unique pour BIOS et UEFI.
- Le double DHCP est maîtrisé par `dhcp-userclass` / `dhcp-boot=tag:ipxe`.
- iPXE fournit un shell réseau pour le diagnostic (`chain`, `ifstat`, `dhcp`).
- UEFI nécessite Secure Boot désactivé (iPXE non signé).
- Le binaire iPXE vient du paquet `ipxe-bootimgs` ; le chemin est recherché par
  `find` car les distributions le placent différemment.
- Si iPXE ne démarre pas sur une NIC exotique, le fallback PXELINUX est
  immédiatement disponible.

## Alternatives rejetées

- **PXELINUX seul** : UEFI et diagnostic moins bons.
- **GRUB** : configuration plus lourde, pas d'avantage ici.

## Références

- `pxe/menu.ipxe.in`, `pxe/dnsmasq.conf.in`
- `scripts/setup-host.sh` (installation des chargeurs)
