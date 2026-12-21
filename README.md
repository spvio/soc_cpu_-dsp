
# Context

I started this project before taking computer architecture because I wanted to explore designing a CPU microarchitecture from scratch, without being biased toward standard implementations. Since this processor does not implement exceptions, I chose to update its control state directly in the execute stage rather than waiting until writeback. As a fun side quest, I also integrated a dedicated DSP unit with an FFT. That part of the project taught me a lot about metastability and safely crossing clock domains on an FPGA!


## Key Highlights

- Pipelined RV32I datapath
- Data forwarding and load-use hazard detection
- Conditional branches, `JAL`, and `JALR`
- Byte, halfword, and word loads and stores
- Signed and unsigned comparisons and loads
- Unified dual-port instruction and data memory model
- I2S stereo receiver with left-channel sample capture
- Asynchronous FIFO using Gray-code pointer synchronization
- 256-point radix-2 Stockham FFT
- Q1.15 twiddle factors and 32-bit complex sample storage
- Ping-pong FFT memory banks
- CPU and DSP simulation coverage

## CPU Architecture

### Hand-drawn Datapath

<img src="assets/Datapath.jpg" alt="Hand-drawn RV32I CPU datapath" width="700">


### Pipeline State

<img src="assets/Pipeline_Diagram.jpg" alt="RV32I CPU pipeline-state diagram" width="700">

### Supported Instruction Classes

The current datapath supports:

- Register ALU: `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND`
- Immediate ALU: `ADDI`, `SLLI`, `SLTI`, `SLTIU`, `XORI`, `SRLI`, `SRAI`, `ORI`, `ANDI`
- Upper immediate: `LUI`, `AUIPC`
- Loads: `LB`, `LH`, `LW`, `LBU`, `LHU`
- Stores: `SB`, `SH`, `SW`
- Branches: `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`
- Jumps: `JAL`, `JALR`

System instructions, exceptions, interrupts, and privileged architecture are not currently implemented.

### Hazard Handling

The forwarding unit compares the execute-stage source registers against destination registers in the EX/MEM and MEM/WB stages.

```text
00 = register-file value
10 = forward from EX/MEM using alu_mem
01 = forward from MEM/WB using wb_value
```

EX/MEM forwarding has priority because it contains the newest result. The same `src2_fwd` selection is used for ALU operands and store data.

A dependent instruction stalls for one cycle after a load because the loaded value is not available in `alu_mem`. During a stall:

- The PC holds its value
- The instruction register holds its value
- `fetch_pc` holds its value
- A NOP is inserted into the execute stage

Taken branches and jumps redirect the PC from the execute-stage ALU output and flush younger instructions.

## Audio DSP Architecture
-will update soon..

## Repository Layout



## Running the Simulations

The following examples use Icarus Verilog and should be run from the `Soc` directory.

### CPU Integration Test

```bash
iverilog -g2012 -s testbench -o /tmp/cpu_tb \
  pipeline_cpu/p_cpu.sv \
  pipeline_cpu/pipeline.sv \
  pipeline_cpu/ALU/alu.sv \
  pipeline_cpu/MEMORY/p_memory.sv \
  pipeline_cpu/REGISTERS/p_registers.sv \
  pipeline_cpu/RST/rst.sv \
  pipeline_cpu/testbench_tb.sv

vvp /tmp/cpu_tb
```

### ALU Branch Test

```bash
iverilog -g2012 -s alu_test -o /tmp/alu_tb \
  pipeline_cpu/ALU/alu.sv \
  pipeline_cpu/ALU/alu_tb.sv

vvp /tmp/alu_tb
```

### DSP Integration Test

```bash
iverilog -g2012 -s testbench -o /tmp/dsp_tb \
  DSP_UNIT/i2s_fifo.sv \
  DSP_UNIT/fourier.sv \
  DSP_UNIT/dsp_unit.sv \
  DSP_UNIT/testbench_tb.sv

vvp /tmp/dsp_tb
```

The DSP testbench reports each completed FFT frame and displays the complex value of bin zero.

## Verification Completed

Development-time simulations have covered:

- RV32I register and immediate arithmetic
- Signed and unsigned comparisons
- Logical and arithmetic shifts
- Forwarding from EX/MEM and MEM/WB
- Load-use stalls
- Store-data forwarding
- Byte, halfword, and word memory operations
- Signed and unsigned load extension
- All six RV32I branch conditions
- `JAL` and `JALR` targets and link addresses
- Pipeline flushing
- Consecutive DSP frames
- FFT impulse response across all 256 bins

## Vivado Utilization and Timing Reports

The batch script `scripts/vivado_reports.tcl` synthesizes and implements the CPU
or DSP, then writes LUT, flip-flop, BRAM, DSP-slice, clock, and timing reports.
Run it from the repository root and replace the example part with the exact part
number shown for your FPGA in Vivado.

```bash
# CPU at a requested 100 MHz (10 ns period)
vivado -mode batch -source scripts/vivado_reports.tcl \
  -tclargs cpu xc7a35tcpg236-1 10.0

# DSP at 100 MHz with a 3.429 MHz I2S bit clock
vivado -mode batch -source scripts/vivado_reports.tcl \
  -tclargs dsp xc7a35tcpg236-1 10.0 291.63
```

Reports are written under `build/vivado_reports/cpu/` or
`build/vivado_reports/dsp/`. The main results are:

- `post_route_utilization.rpt` for LUT, register, BRAM, and DSP usage
- `post_route_timing_summary.rpt` for setup/hold timing and WNS
- `worst_setup_paths.rpt` for the ten worst routed setup paths
- `critical_path_summary.txt` for worst-path endpoints, delay, logic levels, and slack
- `post_synth_methodology.rpt`, `methodology.rpt`, and `post_route_drc.rpt` for warnings and design-rule findings
- `clock_estimate.txt` for a convenient approximate maximum clock frequency
- `cdc.rpt` for DSP clock-domain crossing analysis

The CPU and DSP currently have separate top-level modules, so they must be
reported separately until a combined SoC top level is added.

## Building and Programming the FPGA

`scripts/vivado_build.tcl` synthesizes, implements, and writes a bitstream. It
can also load that bitstream into a board connected over JTAG. A ready-to-use
CPU constraint file is included for the Digilent Basys 3.

Build the Basys 3 CPU bitstream without programming the board:

```bash
vivado -mode batch -source scripts/vivado_build.tcl \
  -tclargs cpu xc7a35tcpg236-1 constraints/basys3_cpu.xdc build
```

Build it and program a powered, USB-connected Basys 3:

```bash
vivado -mode batch -source scripts/vivado_build.tcl \
  -tclargs cpu xc7a35tcpg236-1 constraints/basys3_cpu.xdc program
```

Build and program an Avnet ZedBoard:

```bash
# Build the bitstream and require routed timing to pass
vivado -mode batch -source scripts/zedboard_build.tcl

# Then build and program a powered board connected over JTAG
vivado -mode batch -source scripts/zedboard_build.tcl -tclargs program
```

The bitstream and reports are written under `build/vivado/cpu/`. The FPGA SRAM
configuration is temporary and is lost when power is removed; programming the
on-board configuration flash is a separate operation.

The ZedBoard flow targets `xc7z020clg484-1`, uses the 100 MHz PL oscillator,
and maps SW0 to reset and PC bits 27:20 to LD0-LD7. A successful command means
the CPU inferred at least one physical RAMB primitive and both post-route setup
and hold timing passed. Use `resume_metrics.txt` for a compact summary, and
confirm its figures against the authoritative timing and utilization reports
before putting them on a resume.

For another board, pass its exact Vivado part number and an XDC file that maps
every top-level port. The CPU ports are `clk`, `sw`, and `debug_pc`; `debug_pc`
displays PC bits 27:20 on eight user LEDs. The DSP ports are `clk`, `tx_clk`,
`wl`, `sda`, `fifo_full`, `fifo_empty`, and `result_valid`; the DSP therefore
needs a board-specific XDC for its I2S pins and status outputs.

## Current Limitations and Next Steps



## Tools

- SystemVerilog
- Icarus Verilog
- Python and NumPy for FFT reference modeling
- C++ LUT generation utilities
