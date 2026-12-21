// Synthesis-only wrapper for collecting realistic DSP utilization and timing.
// Keeping the FFT bins internal avoids turning 512 array elements into FPGA pins.
module dsp_synth_top #(
    parameter FIFO_LEN = 256,
    parameter SIN_LUT_FILE = "DSP_UNIT/sin_lut.txt",
    parameter COS_LUT_FILE = "DSP_UNIT/cos_lut.txt"
)(
    input  logic clk,
    input  logic tx_clk,
    input  logic wl,
    input  logic sda,
    output logic fifo_full,
    output logic fifo_empty,
    output logic result_valid
);

logic signed [31:0] bins_r [FIFO_LEN-1:0];
logic signed [31:0] bins_i [FIFO_LEN-1:0];

// Preserve the accelerator even though the large result arrays are not pins.
(* DONT_TOUCH = "yes" *) dsp_unit #(
    .FIFO_LEN(FIFO_LEN),
    .SIN_LUT_FILE(SIN_LUT_FILE),
    .COS_LUT_FILE(COS_LUT_FILE)
) dut (
    .clk(clk),
    .tx_clk(tx_clk),
    .wl(wl),
    .sda(sda),
    .fifo_full(fifo_full),
    .fifo_empty(fifo_empty),
    .result_valid(result_valid),
    .BINS_R(bins_r),
    .BINS_I(bins_i)
);

endmodule
