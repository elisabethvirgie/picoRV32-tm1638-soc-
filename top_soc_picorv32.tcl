# Script sintesis Yosys: Verilog RTL -> netlist iCE40
# Dijalankan dari folder utama proyek:  yosys -c tcl/top_soc_picorv32.tcl
# (atau: make syn)

# harus sebelum "yosys -import" karena memakai perintah Tcl biasa
source tcl/hex2word.tcl

yosys -import

set top_level "top_soc_picorv32"
set src_files [list \
    rtl/top_soc_picorv32.v \
    rtl/picorv32.v \
    rtl/picorv32_axi.v \
    rtl/picorv32_axi_adapter.v \
    rtl/picorv32_pcpi_mul.v \
    rtl/picorv32_pcpi_fastmul.v \
    rtl/picorv32_pcpi_div.v \
    rtl/axi4_lite_interconnect_m1s4.v \
    rtl/axi_rom.v \
    rtl/axi_ram.v \
    rtl/axi_gpio.v \
    rtl/axi_tm1638.v \
    rtl/tm1638.v \
]

# 1. baca RTL
foreach f $src_files { read_verilog $f }

# 2. sintesis ke sel iCE40
synth_ice40 -top $top_level -json build/${top_level}_netlist.json

# 3. netlist Verilog dan statistik
write_verilog -noattr build/${top_level}_netlist.v
stat
