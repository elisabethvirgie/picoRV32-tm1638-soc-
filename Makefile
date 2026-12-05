# SoC PicoRV32 untuk iCESugar v1.5 (iCE40UP5K-SG48)
#
#   make syn    sintesis RTL -> netlist (Yosys)
#   make sim    simulasi (Icarus Verilog)
#   make pnr    place and route (nextpnr-ice40)
#   make bit    bitstream (icepack)
#   make prog   flashing ke board (icesprog)
#
# Jalankan dari CMD, setelah mengaktifkan OSS CAD Suite:  call setenv.bat
#   make prog DRIVE=E:   -> salin bitstream ke drive iCELink (tanpa icesprog)

SHELL := cmd.exe

TOP_LEVEL = top_soc_picorv32

DIR_BUILD = build
DIR_CONS  = constraints
DIR_RTL   = rtl
DIR_TB    = tb
DIR_TCL   = tcl

RTL     = $(wildcard $(DIR_RTL)/*.v)
NETLIST = $(DIR_BUILD)/$(TOP_LEVEL)_netlist.json
ASC     = $(DIR_BUILD)/$(TOP_LEVEL).asc
BIN     = $(DIR_BUILD)/$(TOP_LEVEL).bin
PCF     = $(DIR_CONS)/$(TOP_LEVEL).pcf

.PHONY: all hex syn sim sim_sys sim_ram pnr bit prog flash clean

all:
	$(MAKE) syn
	$(MAKE) pnr
	$(MAKE) bit

# firmware.hex -> build/firmware32.hex (juga membuat folder build)
hex:
	yosys -q -c $(DIR_TCL)/hex2word.tcl

syn:
	yosys -c $(DIR_TCL)/$(TOP_LEVEL).tcl

sim: sim_sys sim_ram

sim_sys: hex
	iverilog -g2012 -s $(TOP_LEVEL)_tb -o $(DIR_BUILD)/$(TOP_LEVEL)_sim $(RTL) $(DIR_TB)/$(TOP_LEVEL)_tb.v
	vvp -n $(DIR_BUILD)/$(TOP_LEVEL)_sim

sim_ram: hex
	iverilog -g2012 -s axi_ram_tb -o $(DIR_BUILD)/axi_ram_sim $(DIR_RTL)/axi_ram.v $(DIR_TB)/axi_ram_tb.v
	vvp -n $(DIR_BUILD)/axi_ram_sim

pnr:
	nextpnr-ice40 --up5k --package sg48 --json $(NETLIST) --pcf $(PCF) --asc $(ASC) --freq 12

bit:
	icepack $(ASC) $(BIN)

prog:
ifdef DRIVE
	copy /B $(subst /,\,$(BIN)) $(DRIVE)
else
	icesprog $(BIN)
endif

# nama target pada template
flash: prog

clean:
	if exist $(DIR_BUILD) rmdir $(DIR_BUILD) /S /Q
