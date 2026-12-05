# PicoRV32 SoC with TM1638 LED & KEY Module on iCESugar v1.5

A minimal RISC-V System-on-Chip (SoC) implementation for the iCE40UP5K FPGA on the iCESugar v1.5 development board. The project integrates a PicoRV32 processor, an AXI4-Lite interconnect, memory modules, GPIO, and a TM1638 LED & KEY display interface.

The design is developed using an open-source FPGA toolchain, including Yosys, nextpnr, icepack, and Icarus Verilog.

The project directory structure is adapted from [oss-cad-suite-tcl-template](https://github.com/arumdapta98/oss-cad-suite-tcl-template).

**Demo Video:** Final Project Demo Video.mp4
https://github.com/user-attachments/assets/def71301-1723-4512-9bbb-9bb9cc382cf8 

## 1. System Architecture

PicoRV32 acts as the AXI4-Lite master and communicates with four slave modules through a 1-master, 4-slave interconnect.

```text
                         +--> axi_rom      0x0000_0000   Program Memory (8 KB)
PicoRV32 -- interconnect +--> axi_ram      0x0001_0000   Data Memory (2 KB)
             m1s4        +--> axi_gpio     0x0002_0000   16 GPIO Signals
                         +--> axi_tm1638   0x0003_0000   TM1638 Interface
```

### RTL Module Description

| File | Description |
|---|---|
| `top_soc_picorv32.v` | Top-level SoC integration and power-on reset |
| `picorv32.v` | PicoRV32 processor core |
| `picorv32_axi.v` | AXI interface for PicoRV32 |
| `picorv32_axi_adapter.v` | AXI bus adapter |
| `picorv32_pcpi_*.v` | PCPI multiplication and division units |
| `axi4_lite_interconnect_m1s4.v` | AXI4-Lite interconnect (1 master, 4 slaves) |
| `axi_rom.v` | Program memory |
| `axi_ram.v` | Data memory |
| `axi_gpio.v` | GPIO peripheral |
| `axi_tm1638.v` | AXI interface for the TM1638 module |
| `tm1638.v` | TM1638 serial communication controller |
| `firmware.hex` | Firmware image executed by the processor |

## 2. Firmware Implementation

The SoC uses the assignment-provided firmware stored in `rtl/firmware.hex`. The firmware image is used without modification.

Its disassembled instructions are shown below:

```asm
lui  x5, 0x30
addi x6, x0, 0
addi x4, x0, 1
sw   x6, 0(x5)
addi x6, x6, 3
jal  x0, -8
```

The firmware continuously writes incrementing values to the TM1638 peripheral, with an increment step of three.

Several hardware-side configurations support the execution of this firmware:

| Firmware Characteristic | Hardware Implementation |
|---|---|
| One byte per line in the HEX image | `tcl/hex2word.tcl` converts it into a 32-bit little-endian memory image |
| Peripheral access at `0x0003_0000` | The TM1638 interface is mapped to this address |
| No software-generated delay | The AXI TM1638 module introduces an approximately 0.2-second write-response hold using `TM_WRITE_HOLD` |

The RAM and GPIO peripherals remain integrated into the SoC, although they are not accessed by the current firmware. Consequently, the GPIO outputs remain low during execution.

## 3. Hardware Configuration

**Target platform:**
- Development board: iCESugar v1.5
- FPGA: Lattice iCE40UP5K-SG48
- Clock frequency: 12 MHz
- Display module: TM1638 LED & KEY

Before operating the design, remove the UART jumpers P4 and P6 from the board. Pin 4 is assigned to the TM1638 clock signal, and the jumpers may interfere with normal display operation.

### TM1638 Pin Connections

| TM1638 Signal | Board Connection | FPGA Pin |
|---|---|---|
| VCC | PMOD1 pin 6 (3.3 V) | — |
| GND | PMOD1 pin 5 (GND) | — |
| STB | PMOD1 | 9 |
| CLK | PMOD1 | 4 |
| DIO | PMOD1 | 2 |

Use the 3.3 V supply and ensure that the FPGA board and TM1638 module share a common ground.

The complete FPGA pin assignment is available in `constraints/top_soc_picorv32.pcf`.

GPIO signals `gpio[5:7]` are assigned to PMOD3 because PMOD1 is occupied by the TM1638 interface.

## 4. Build and Execution

### Requirements

- Windows operating system
- OSS CAD Suite
- Make utility (`mingw32-make`)

Update the OSS CAD Suite installation directory in `setenv.bat` before building the project.

For convenience, place the project in a directory without spaces, for example:

```bat
D:\proyek\uasy
```

Open Command Prompt and initialize the development environment:

```bat
cd /d D:\proyek\uasy
call setenv.bat
```

All build commands should be executed from the project root directory.

### Available Commands

| Command | Description |
|---|---|
| `make syn` | Performs RTL synthesis using Yosys |
| `make sim` | Executes RTL simulation using Icarus Verilog |
| `make pnr` | Runs place-and-route using nextpnr-ice40 |
| `make bit` | Generates the FPGA bitstream using icepack |
| `make prog` | Programs the FPGA using icesprog |
| `make prog DRIVE=E:` | Copies the bitstream to the iCELink drive |
| `make all` | Executes synthesis, place-and-route, and bitstream generation |
| `make clean` | Removes the build directory |

### Recommended Build Sequence

```bat
make sim
make all
make prog
```

Note: The Windows command sequence is provided as the intended workflow and may require adjustments depending on the local toolchain configuration.

## 5. Expected Hardware Behavior

After programming the FPGA, the TM1638 module displays a hexadecimal counter on its four rightmost seven-segment digits.

The counter increases by three approximately every 0.2 seconds:

```text
0000 → 0003 → 0006 → 0009 → 000C → 000F → 0012 → ...
```

The eight LEDs display the least significant byte of the counter in binary.

Additional display behavior:
- The four leftmost seven-segment digits remain off.
- The TM1638 buttons are not used.
- The counter restarts from `0000` after disconnecting and reconnecting the USB connection.

## 6. Simulation and Verification

Two testbench files are included in the project.

| Testbench | Verification Purpose |
|---|---|
| `tb/top_soc_picorv32_tb.v` | Verifies processor execution of the firmware and checks the TM1638 output sequence |
| `tb/axi_ram_tb.v` | Tests RAM read/write operations, including byte-enable functionality |

### FPGA Resource Utilization

The reported implementation results are:

| Resource | Utilization |
|---|---:|
| Logic Cells | 2504 / 5280 (47%) |
| Block RAM | 23 / 30 (76%) |
| Maximum Frequency | Approximately 26 MHz |
| Target Clock | 12 MHz |

Yosys may generate warnings in `axi_gpio.v` regarding out-of-range part-selects and limited tri-state support. These warnings were observed in the project and did not prevent the reported build from completing.

## 7. Known Limitations

The current implementation has the following limitations:

- Transactions to unmapped addresses may cause the bus to remain in a waiting state.
- Write transactions to ROM are not supported and may also cause the bus to wait indefinitely.
- TM1638 key inputs are not currently implemented.
- The current firmware does not exercise the RAM or GPIO peripherals.

## 8. Project Directory Structure

```text
picoRV32-tm1638-soc/
│
├── constraints/
│   └── top_soc_picorv32.pcf
│
├── rtl/
│   ├── top_soc_picorv32.v
│   ├── picorv32.v
│   ├── picorv32_axi.v
│   ├── picorv32_axi_adapter.v
│   ├── picorv32_pcpi_*.v
│   ├── axi4_lite_interconnect_m1s4.v
│   ├── axi_rom.v
│   ├── axi_ram.v
│   ├── axi_gpio.v
│   ├── axi_tm1638.v
│   ├── tm1638.v
│   └── firmware.hex
│
├── tb/
│   ├── top_soc_picorv32_tb.v
│   └── axi_ram_tb.v
│
├── tcl/
│   ├── hex2word.tcl
│   └── top_soc_picorv32.tcl
│
├── Makefile
├── setenv.bat
└── README.md
```

## 9. Author and Acknowledgements

**Author:** Elisabeth Virginia Putri Harmadianti

This project was developed as part of a university FPGA and digital system design assignment.

The PicoRV32 processor source files are retained as third-party IP. Their original copyright and licensing notices should remain intact.

Contributions and design references from collaborators should be acknowledged appropriately.

---

**Built with:** Verilog · RISC-V · PicoRV32 · AXI4-Lite · Yosys · nextpnr · Icarus Verilog · iCE40UP5K

