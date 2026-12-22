`timescale 1ns/1ps

import cpu_pkg::*;

module pipeline(
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        branch_taken,
    input  logic [31:0] ir,
    input  logic [31:0] pc,
    input  logic [31:0] alu_result,
    input  logic [1:0]  load_offset,
    output logic [1:0]  load_offset_mem,
    input  logic [31:0] load_data,
    output control_t    ir_dec_ctrl,
    output control_t    dec_exc_ctrl,
    output control_t    exc_mem_ctrl,
    output control_t    mem_wb_ctrl,
    output logic [31:0] execute_ir,
    output logic [31:0] memory_ir,
    output logic [31:0] writeback_ir,
    output logic [31:0] imm_execute,
    output logic [31:0] execute_pc,
    output logic [31:0] alu_mem,
    output logic [31:0] alu_wb,
    output logic [31:0] load_wb,
    output logic [31:0] wb_pc
);

logic [31:0] imm_decode;
logic [31:0] fetch_pc;
logic [31:0] memory_pc;
logic [31:0] writeback_pc;
logic        flush;
logic        redirect_taken;

assign wb_pc = writeback_pc;
assign redirect_taken = branch_taken || dec_exc_ctrl.jump;

always_comb begin : DECODE
    ir_dec_ctrl = NOP_ctrl;
    ir_dec_ctrl.func3 = ir[14:12];

    case (ir[6:0])
        7'h03: begin : LOAD_I_TYPE
            ir_dec_ctrl.pc_en       = 1'b1;
            ir_dec_ctrl.load_en     = 1'b1;
            ir_dec_ctrl.func4       = 4'b0000;
            ir_dec_ctrl.wb          = 1'b1;
            ir_dec_ctrl.wb_sel      = WB_LOAD;
            ir_dec_ctrl.uses_rs1    = 1'b1;
            ir_dec_ctrl.uses_rs2    = 1'b0;
            ir_dec_ctrl.src1        = 1'b1;
            ir_dec_ctrl.src2        = 1'b0;
            ir_dec_ctrl.sign_extend = !ir[14];
            case (ir[13:12])
                2'b00: ir_dec_ctrl.mem_type = BYTE;
                2'b01: ir_dec_ctrl.mem_type = HALF;
                default: ir_dec_ctrl.mem_type = WORD;
            endcase
        end

        7'h23: begin : STORE_S_TYPE
            ir_dec_ctrl.pc_en = 1'b1;
            ir_dec_ctrl.we_b  = 1'b1;
            ir_dec_ctrl.func4 = 4'b0000;
            ir_dec_ctrl.uses_rs1 = 1'b1;
            ir_dec_ctrl.uses_rs2 = 1'b1;
            ir_dec_ctrl.src1  = 1'b1;
            ir_dec_ctrl.src2  = 1'b0;
            case (ir[13:12])
                2'b00: ir_dec_ctrl.mem_type = BYTE;
                2'b01: ir_dec_ctrl.mem_type = HALF;
                default: ir_dec_ctrl.mem_type = WORD;
            endcase
        end

        7'h13: begin : ALU_I_TYPE
            ir_dec_ctrl.pc_en  = 1'b1;
            ir_dec_ctrl.func4  = {1'b0, ir[14:12]};
            ir_dec_ctrl.wb     = 1'b1;
            ir_dec_ctrl.wb_sel = WB_ALU;
            ir_dec_ctrl.uses_rs1 = 1'b1;
            ir_dec_ctrl.uses_rs2 = 1'b0;
            ir_dec_ctrl.src1   = 1'b1;
            ir_dec_ctrl.src2   = 1'b0;
        end

        7'h33: begin : ALU_R_TYPE
            ir_dec_ctrl.pc_en = 1'b1;
            ir_dec_ctrl.func4 = {
                (ir[14:12] == 3'b000) && ir[30],
                ir[14:12]
            };
            ir_dec_ctrl.wb     = 1'b1;
            ir_dec_ctrl.wb_sel = WB_ALU;
            ir_dec_ctrl.uses_rs1 = 1'b1;
            ir_dec_ctrl.uses_rs2 = 1'b1;
            ir_dec_ctrl.src1   = 1'b1;
            ir_dec_ctrl.src2   = 1'b1;
        end

        7'h37: begin : LUI_U_TYPE
            ir_dec_ctrl.pc_en  = 1'b1;
            ir_dec_ctrl.func4  = 4'b0000;
            ir_dec_ctrl.wb     = 1'b1;
            ir_dec_ctrl.wb_sel = WB_ALU;
            ir_dec_ctrl.src1   = 1'b0;
            ir_dec_ctrl.src2   = 1'b0;
        end

        7'h17: begin : AUIPC_U_TYPE
            ir_dec_ctrl.pc_en  = 1'b1;
            ir_dec_ctrl.func4  = 4'b0000;
            ir_dec_ctrl.wb     = 1'b1;
            ir_dec_ctrl.wb_sel = WB_ALU;
            ir_dec_ctrl.src1   = 1'b0;
            ir_dec_ctrl.src2   = 1'b0;
        end

        7'h63: begin : BRANCH_B_TYPE
            ir_dec_ctrl.pc_en    = 1'b1;
            ir_dec_ctrl.isbranch = 1'b1;
            ir_dec_ctrl.func4    = 4'b0000;
            ir_dec_ctrl.uses_rs1 = 1'b1;
            ir_dec_ctrl.uses_rs2 = 1'b1;
            ir_dec_ctrl.src1     = 1'b0;
            ir_dec_ctrl.src2     = 1'b0;
        end



        // Jump is unconditional.
        7'h6f: begin : JAL_J_TYPE
            ir_dec_ctrl.pc_en  = 1'b1;
            ir_dec_ctrl.jump   = 1'b1;
            ir_dec_ctrl.func4  = 4'b0000;
            ir_dec_ctrl.wb     = 1'b1;
            ir_dec_ctrl.wb_sel = WB_PC4;
            ir_dec_ctrl.src1   = 1'b0;
            ir_dec_ctrl.src2   = 1'b0;
        end

        7'h67: begin : JALR_I_TYPE
            ir_dec_ctrl.pc_en  = 1'b1;
            ir_dec_ctrl.jump   = 1'b1;
            ir_dec_ctrl.func4  = 4'b0000;
            ir_dec_ctrl.wb     = 1'b1;
            ir_dec_ctrl.wb_sel = WB_PC4;
            ir_dec_ctrl.uses_rs1 = 1'b1;
            ir_dec_ctrl.uses_rs2 = 1'b0;
            ir_dec_ctrl.src1   = 1'b1;
            ir_dec_ctrl.src2   = 1'b0;
        end

        default: ir_dec_ctrl = NOP_ctrl;
    endcase
end

always_comb begin : IMMEDIATE_DECODE
    case (ir[6:0])
        7'h03, 7'h13, 7'h67:
            imm_decode = {{20{ir[31]}}, ir[31:20]};
        7'h23:
            imm_decode = {{20{ir[31]}}, ir[31:25], ir[11:7]};
        7'h63:
            imm_decode = {{19{ir[31]}}, ir[31], ir[7], ir[30:25],
                          ir[11:8], 1'b0};
        7'h6f:
            imm_decode = {{11{ir[31]}}, ir[31], ir[19:12],
                          ir[20], ir[30:21], 1'b0};
        7'h17, 7'h37:
            imm_decode = {ir[31:12], 12'b0};
        default:
            imm_decode = 32'd0;
    endcase
end

always_ff @(posedge clk) begin : PIPELINE_REGISTERS
    if (rst) begin
        flush           <= 1'b0;
        dec_exc_ctrl    <= NOP_ctrl;
        exc_mem_ctrl    <= NOP_ctrl;
        mem_wb_ctrl     <= NOP_ctrl;
        execute_ir      <= 32'd0;
        memory_ir       <= 32'd0;
        writeback_ir    <= 32'd0;
        imm_execute     <= 32'd0;
        fetch_pc        <= 32'd0;
        execute_pc      <= 32'd0;
        memory_pc       <= 32'd0;
        writeback_pc    <= 32'd0;
        alu_mem         <= 32'd0;
        load_offset_mem <= 2'b00;
        alu_wb          <= 32'd0;
        load_wb         <= 32'd0;
    end else begin
        flush          <= redirect_taken;
        exc_mem_ctrl   <= dec_exc_ctrl;
        mem_wb_ctrl    <= exc_mem_ctrl;
        memory_ir      <= execute_ir;
        writeback_ir   <= memory_ir;
        memory_pc      <= execute_pc;
        writeback_pc   <= memory_pc;
        alu_mem        <= alu_result;
        // Keep the byte offset aligned with the synchronous BRAM response.
        load_offset_mem <= load_offset;
        alu_wb         <= alu_mem;
        load_wb        <= load_data;

        if (redirect_taken || flush) begin
            dec_exc_ctrl <= NOP_ctrl;
            execute_ir   <= 32'd0;
            imm_execute  <= 32'd0;
            execute_pc   <= 32'd0;

            if (flush)
                fetch_pc <= pc;
        end

        else if (stall) begin
            dec_exc_ctrl <= NOP_ctrl;
            execute_ir   <= 32'd0;
            imm_execute  <= 32'd0;
            execute_pc   <= 32'd0;
        end else begin
            dec_exc_ctrl <= ir_dec_ctrl;
            execute_ir   <= ir;
            imm_execute  <= imm_decode;
            execute_pc   <= fetch_pc;
            fetch_pc     <= pc;
        end
    end
end

endmodule
