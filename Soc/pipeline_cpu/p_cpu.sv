`timescale 1ns/1ps

import cpu_pkg::*;

module cpu #(
    parameter PROGRAM_FILE = ""
)(
    input  logic       clk,
    input  logic       sw,
    output logic [7:0] debug_led
);

logic rst;
logic stall;
logic branch_condition;
logic branch_taken;
logic jump_taken;

logic [31:0] pc_value;
logic [31:0] ir_fetch;
logic [31:0] execute_ir;
logic [31:0] memory_ir;
logic [31:0] writeback_ir;
logic [31:0] imm_execute;
logic [31:0] execute_pc;
logic [31:0] alu_result;
logic [31:0] alu_mem;
logic [31:0] alu_wb;
logic [31:0] wb_pc;
logic [31:0] redirect_target;
logic [31:0] pc_target;
logic [31:0] data_address;
logic [1:0]  load_offset_mem;
logic [31:0] load_data;
logic [31:0] load_wb;
logic [31:0] wb_value;
logic [31:0] reg_val1;
logic [31:0] reg_val2;
logic [31:0] execute_src1;
logic [31:0] execute_src2;
logic [31:0] debug_reg_value;

control_t ir_dec_ctrl;
control_t dec_exc_ctrl;
control_t exc_mem_ctrl;
control_t mem_wb_ctrl;
control_t fetch_control;

assign debug_led = debug_reg_value[7:0];
assign fetch_control = make_fetch_ctrl();
assign branch_taken = dec_exc_ctrl.isbranch && branch_condition;
assign jump_taken = dec_exc_ctrl.jump;

agu pc_agu(
    .base(execute_pc),
    .imm(imm_execute),
    .addr(pc_target)
);

agu data_agu(
    .base(execute_src1),
    .imm(imm_execute),
    .addr(data_address)
);

// JALR shares the register-relative adder and clears target bit zero.
assign redirect_target = (jump_taken && (execute_ir[6:0] == 7'h67))
                       ? {data_address[31:1], 1'b0}
                       : pc_target;

always_comb begin : WRITEBACK_SELECT
    case (mem_wb_ctrl.wb_sel)
        WB_LOAD: wb_value = load_wb;
        WB_PC4:  wb_value = wb_pc + 32'd4;
        default: wb_value = alu_wb;
    endcase
end

rst rst_inst(
    .clk(clk),
    .sw(sw),
    .rst(rst)
);

pc pc_inst(
    .clk(clk),
    .rst(rst),
    .stall(stall),
    .branch_taken(branch_taken),
    .jump(jump_taken),
    .fetch_ctrl(fetch_control),
    .branch_target(redirect_target),
    .pc(pc_value)
);

pipeline pipeline_inst(
    .clk(clk),
    .rst(rst),
    .stall(stall),
    .branch_taken(branch_taken),
    .ir(ir_fetch),
    .pc(pc_value),
    .alu_result(alu_result),
    .load_offset(data_address[1:0]),
    .load_offset_mem(load_offset_mem),
    .load_data(load_data),
    .ir_dec_ctrl(ir_dec_ctrl),
    .dec_exc_ctrl(dec_exc_ctrl),
    .exc_mem_ctrl(exc_mem_ctrl),
    .mem_wb_ctrl(mem_wb_ctrl),
    .execute_ir(execute_ir),
    .memory_ir(memory_ir),
    .writeback_ir(writeback_ir),
    .imm_execute(imm_execute),
    .execute_pc(execute_pc),
    .alu_mem(alu_mem),
    .alu_wb(alu_wb),
    .load_wb(load_wb),
    .wb_pc(wb_pc)
);

memory #(
    .INIT_FILE(PROGRAM_FILE)
) memory_inst(
    .clk(clk),
    .stall(stall),
    .pc(pc_value),
    .data_address(data_address),
    .store_data(execute_src2),
    .request_ctrl(dec_exc_ctrl),
    .receive_offset(load_offset_mem),
    .receive_ctrl(exc_mem_ctrl),
    .ir(ir_fetch),
    .load_data(load_data)
);

registers register_inst(
    .clk(clk),
    .reg1(ir_fetch[19:15]),
    .reg2(ir_fetch[24:20]),
    .we(mem_wb_ctrl.wb),
    .reg_w(writeback_ir[11:7]),
    .wb_val(wb_value),
    .reg_val1(reg_val1),
    .reg_val2(reg_val2),
    .debug_reg(debug_reg_value)
);

harzards hazard_inst(
    .src1(ir_fetch[19:15]),
    .src2(ir_fetch[24:20]),
    .we_e(dec_exc_ctrl.wb),
    .load_en(dec_exc_ctrl.load_en),
    .reg_e(execute_ir[11:7]),
    .uses_rs1(ir_dec_ctrl.uses_rs1),
    .uses_rs2(ir_dec_ctrl.uses_rs2),
    .stall(stall)
);

fwd_network forwarding_inst(
    .i_src1(reg_val1),
    .i_src2(reg_val2),
    .mem_val(alu_mem),
    .wb_val(wb_value),
    .reg_src1(execute_ir[19:15]),
    .reg_src2(execute_ir[24:20]),
    .reg_m(memory_ir[11:7]),
    .reg_w(writeback_ir[11:7]),
    .we_m(exc_mem_ctrl.wb),
    .we_w(mem_wb_ctrl.wb),
    .o_src1(execute_src1),
    .o_src2(execute_src2)
);

alu alu_inst(
    .execute_pc(execute_pc),
    .execute_ctrl(dec_exc_ctrl),
    .execute_ir(execute_ir),
    .imm_execute(imm_execute),
    .rs1val(execute_src1),
    .rs2val(execute_src2),
    .alu_out(alu_result),
    .branch_condition(branch_condition)
);

endmodule
