`timescale 1ns/1ps

module registers(
    input  logic        clk,
    input  logic [4:0]  reg1,
    input  logic [4:0]  reg2,
    input  logic        we,
    input  logic [4:0]  reg_w,
    input  logic [31:0] wb_val,
    output logic [31:0] reg_val1,
    output logic [31:0] reg_val2,
    output logic [31:0] debug_reg
);

register_file register_file_inst(
    .clk(clk),
    .reg1(reg1),
    .reg2(reg2),
    .we(we),
    .reg_w(reg_w),
    .wb_val(wb_val),
    .reg_val1(reg_val1),
    .reg_val2(reg_val2),
    .debug_reg(debug_reg)
);

endmodule

module register_file(
    input  logic        clk,
    input  logic [4:0]  reg1,
    input  logic [4:0]  reg2,
    input  logic        we,
    input  logic [4:0]  reg_w,
    input  logic [31:0] wb_val,
    output logic [31:0] reg_val1,
    output logic [31:0] reg_val2,
    output logic [31:0] debug_reg
);

logic [31:0] REGISTERS [0:31];

assign debug_reg = REGISTERS[31];

initial begin
    for (integer i = 0; i < 32; i = i + 1)
        REGISTERS[i] = i;
end

/* Discard all architectural writes whose destination is x0. */
always_ff @(posedge clk) begin
    if (we && (reg_w != 5'd0))
        REGISTERS[reg_w] <= wb_val;

    reg_val1 <= REGISTERS[reg1];
    reg_val2 <= REGISTERS[reg2];
end

endmodule
