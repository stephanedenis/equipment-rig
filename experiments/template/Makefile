# @PROJECT@ — open-source FPGA flow for the GW-B856D lab node.
#
# The rig is diskless: `make` writes to build/ inside the tmpfs overlay, which
# is fine for a build, but copy anything you want to keep to /var/lib/rig/work.

PROJECT := @PROJECT@
TOP     := top
BUILD   := build

# iCE40 defaults; override on the command line for another board.
DEVICE  ?= hx8k
PACKAGE ?= ct256
BOARD   ?= ice40_generic

.PHONY: all lint sim synth pnr pack program clean help

all: lint

help:
	@printf '%s\n' \
	  'make lint      Verilator lint' \
	  'make sim       Icarus simulation' \
	  'make synth     Yosys synthesis' \
	  'make pnr       nextpnr place & route' \
	  'make pack      icepack bitstream' \
	  'make program   openFPGALoader'

lint:
	@mkdir -p $(BUILD)
	verilator --lint-only -Wall --top-module $(TOP) rtl/$(TOP).v

sim:
	@mkdir -p $(BUILD)
	iverilog -g2012 -o $(BUILD)/sim.vvp sim/tb_$(TOP).v rtl/$(TOP).v
	vvp $(BUILD)/sim.vvp

synth:
	@mkdir -p $(BUILD)
	yosys -q -p "synth_ice40 -top $(TOP) -json $(BUILD)/$(TOP).json" rtl/$(TOP).v

pnr: synth
	nextpnr-ice40 --$(DEVICE) --package $(PACKAGE) \
	  --json $(BUILD)/$(TOP).json --pcf constraints/pins.pcf \
	  --asc $(BUILD)/$(TOP).asc

pack: pnr
	icepack $(BUILD)/$(TOP).asc $(BUILD)/$(TOP).bin

program: pack
	openFPGALoader -b $(BOARD) $(BUILD)/$(TOP).bin

clean:
	rm -rf $(BUILD)
