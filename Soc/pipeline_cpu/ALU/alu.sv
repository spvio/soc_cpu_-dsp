`timescale 1ns/1ps

import cpu_pkg::*;

module alu(
    input  logic [31:0] execute_pc,
    input  control_t    execute_ctrl,
    input  logic [31:0] execute_ir,
    input  logic [31:0] imm_execute,
    input  logic [31:0] rs1val,
    input  logic [31:0] rs2val,
    output logic [31:0] alu_out,
    output logic        branch_condition
);

logic [31:0] val1;
logic [31:0] val2;

mux_select mux_select_inst(
    .execute_ctrl(execute_ctrl),
    .rs1val(rs1val),
    .rs2val(rs2val),
    .imm(imm_execute),
    .execute_pc(execute_pc),
    .val1(val1),
    .val2(val2)
);

alu_main alu_main_inst(
    .execute_ctrl(execute_ctrl),
    .execute_ir(execute_ir),
    .val1(val1),
    .val2(val2),
    .alu_out(alu_out)
);

condition_code condition_code_inst(
    .rs1val(rs1val),
    .rs2val(rs2val),
    .branch_condition(branch_condition),
    .exec_ctrl(execute_ctrl.func3)
);

endmodule

module mux_select(
    input  control_t    execute_ctrl,
    input  logic [31:0] rs1val,
    input  logic [31:0] rs2val,
    input  logic [31:0] imm,
    input  logic [31:0] execute_pc,
    output logic [31:0] val1,
    output logic [31:0] val2
);

always_comb begin
    val1 = execute_ctrl.src1 ? rs1val : execute_pc;
    val2 = execute_ctrl.src2 ? rs2val : imm;
end

endmodule

module alu_main(
    input  control_t    execute_ctrl,
    input  logic [31:0] execute_ir,
    input  logic [31:0] val1,
    input  logic [31:0] val2,
    output logic [31:0] alu_out
);

always_comb begin : ALU_DECODE
    alu_out = 32'b0;
    if (execute_ir[6:0] == 7'h37)
        alu_out = val2;
    else begin
        case (execute_ctrl.func4)
            4'b0000: alu_out = val1 + val2;
            4'b1000: alu_out = val1 - val2;
            4'b0010: alu_out = ($signed(val1) < $signed(val2)) ? 32'd1 : 32'd0;
            4'b0011: alu_out = (val1 < val2) ? 32'd1 : 32'd0;
            4'b0100: alu_out = val1 ^ val2;
            4'b0110: alu_out = val1 | val2;
            4'b0111: alu_out = val1 & val2;
            4'b0001: alu_out = val1 << val2[4:0];
            4'b0101: begin
                if (execute_ir[30])
                    alu_out = $signed(val1) >>> val2[4:0];
                else
                    alu_out = val1 >> val2[4:0];
            end
            default: alu_out = 32'b0;
        endcase
    end
end

endmodule

/*branch execution unit*/
module condition_code(
    input  logic [2:0]  exec_ctrl,
    input  logic [31:0] rs1val,
    input  logic [31:0] rs2val,
    output logic        branch_condition
);

logic [32:0] subs_res;

typedef struct packed {
    logic eq;
    logic ovrflw;
    logic carry;
    logic sign;
} branch_t;

branch_t cc_ctrl;

always_comb begin : CONTROL_CODE
    subs_res       = {1'b1, rs1val} - {1'b0, rs2val};
    cc_ctrl.eq     = (subs_res[31:0] == '0);
    cc_ctrl.sign   = subs_res[31];
    cc_ctrl.carry  = !subs_res[32];
    cc_ctrl.ovrflw = (rs1val[31] ^ rs2val[31]) &
                     (rs1val[31] ^ subs_res[31]);
end

always_comb begin : BRANCH_DECODE   //happens in exc stage
    branch_condition = 1'b0;
    case (exec_ctrl)
        3'b000: branch_condition = cc_ctrl.eq;
        3'b001: branch_condition = !cc_ctrl.eq;
        3'b100: branch_condition = cc_ctrl.ovrflw ^ cc_ctrl.sign;
        3'b101: branch_condition = !(cc_ctrl.ovrflw ^ cc_ctrl.sign);
        3'b110: branch_condition = cc_ctrl.carry;
        3'b111: branch_condition = !cc_ctrl.carry;
        default: branch_condition = 1'b0;
    endcase
end

endmodule
