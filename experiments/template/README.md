# @PROJECT@

FPGA experiment scaffold for the GW-B856D lab node.

## What this is

A minimal, open-source FPGA flow that runs end-to-end on the diskless node:

| step      | tool                              |
|-----------|-----------------------------------|
| lint      | `verilator --lint-only`           |
| simulate  | `iverilog` + `vvp`                |
| synthesis | `yosys` (`synth_ice40`)           |
| P&R       | `nextpnr-ice40`                   |
| bitstream | `icepack`                         |
| program   | `openFPGALoader`                  |

The template targets an iCE40 (`hx8k`, `ct256`). Change `DEVICE`, `PACKAGE`
and `constraints/pins.pcf` for the board actually wired to the rig.

## Build

```sh
make lint        # Verilator lint
make sim         # Icarus simulation
make synth       # Yosys -> JSON
make pnr         # nextpnr -> ASC
make pack        # icepack -> BIN
make program     # openFPGALoader
```

## Persistence

`/` is a tmpfs overlay: **everything outside `/var/lib/rig` disappears on
reboot**. Copy sources and bitstreams to the persistent NFS share:

```sh
rsync -a --exclude build/ ./ lab@gw-b856d.lab.rig:/var/lib/rig/work/@PROJECT@/
```

Build on the rig (it has the complete toolchain) or on Hauru and only ship the
bitstream. Vendor toolchains (Vivado, Quartus, Gowin EDA) belong in
`/var/lib/rig/tools/`, which is on the persistent mount and already on `PATH`.

## Notes

- `target/` and `build/` are git-ignored; commit sources and constraints only.
- The rig has 8 GB of RAM, no disk and a 2-core Celeron: keep parallel jobs
  modest (`make -j2`).
- For PCIe accelerator work, see `docs/fpga-workflow.md` in the parent repo.
