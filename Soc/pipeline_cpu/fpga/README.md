# ZedBoard CPU smoke test

The FPGA image initializes the inferred block RAM from `program.mem`. The
program checks integer execution, forwarding, `SW`, `LW`, the load-use stall,
and a conditional branch. Register `x31[7:0]` is displayed on LD0-LD7.

- `0xA5`: all smoke-test checks passed.
- `0xE1`: the load/store comparison failed.

From `Soc/pipeline_cpu`, build with:

```bash
vivado -mode batch -source fpga/zedboard_build.tcl
```

With a powered ZedBoard attached over its JTAG USB port, build and program:

```bash
vivado -mode batch -source fpga/zedboard_build.tcl -tclargs program
```

Before programming, set SW0 low. After programming, move SW0 high to create the
CPU reset pulse and start the program. To rerun it, move SW0 low and then high.

The generated bitstream and reports are written to `build/zedboard/`.
