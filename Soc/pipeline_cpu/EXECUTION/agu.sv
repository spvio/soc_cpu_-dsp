`timescale 1ns/1ps

module agu(
    input  logic [31:0] base,
    input  logic [31:0] imm,
    output logic [31:0] addr
);

assign addr = base + imm;

endmodule
