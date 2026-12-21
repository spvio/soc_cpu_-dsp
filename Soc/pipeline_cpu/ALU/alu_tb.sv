`timescale 1ns/1ps
import cpu_pkg::*;

module alu_test;
logic [31:0] execute_pc;
control_t    execute_ctrl;
logic [31:0] execute_ir;
logic [31:0] imm_execute;
logic [31:0] rs1val;
logic [31:0] rs2val;
logic [31:0] alu_out;
logic        branch_condition;

alu dut (
    .execute_pc(execute_pc),
    .execute_ctrl(execute_ctrl),
    .execute_ir(execute_ir),
    .imm_execute(imm_execute),
    .rs1val(rs1val),
    .rs2val(rs2val),
    .alu_out(alu_out),
    .branch_condition(branch_condition)
);

task automatic check_branch(
    input logic [2:0] funct3,
    input logic [31:0] lhs,
    input logic [31:0] rhs,
    input logic expected
);
begin
    execute_ctrl.func3 = funct3;
    rs1val = lhs;
    rs2val = rhs;
    #1;
    if (branch_condition !== expected)
        $error("funct3=%b lhs=%h rhs=%h branch=%b expected=%b",
               funct3, lhs, rhs, branch_condition, expected);
end
endtask

initial begin
    execute_pc   = 32'h0000_0100;
    execute_ctrl = '0;
    execute_ir   = '0;
    imm_execute  = 32'd8;
    rs1val       = '0;
    rs2val       = '0;

    check_branch(3'b000, 32'd5, 32'd5, 1'b1);          // BEQ
    check_branch(3'b001, 32'd5, 32'd6, 1'b1);          // BNE
    check_branch(3'b100, 32'hffff_ffff, 32'd1, 1'b1);  // BLT
    check_branch(3'b101, 32'd1, 32'hffff_ffff, 1'b1);  // BGE
    check_branch(3'b110, 32'd1, 32'hffff_ffff, 1'b1);  // BLTU
    check_branch(3'b111, 32'hffff_ffff, 32'd1, 1'b1);  // BGEU

    $display("ALU branch-condition tests passed");
    $finish;
end

endmodule
