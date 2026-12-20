import cpu_pkg::*;

module fwd_network(
    input  logic [31:0] i_src1,
    input  logic [31:0] i_src2,
    input  logic [31:0] mem_val,
    input  logic [31:0] wb_val,
    input  logic [4:0]  reg_src1,
    input  logic [4:0]  reg_src2,
    input  logic [4:0]  reg_m,
    input  logic [4:0]  reg_w,
    input  logic        we_m,
    input  logic        we_w,
    output logic [31:0] o_src1,
    output logic [31:0] o_src2
);

forward_t fwd_src1;
forward_t fwd_src2;

forward src1_forward(
    .reg_src(reg_src1),
    .reg_m(reg_m),
    .reg_w(reg_w),
    .we_m(we_m),
    .we_w(we_w),
    .forward_sel(fwd_src1)
);

forward src2_forward(
    .reg_src(reg_src2),
    .reg_m(reg_m),
    .reg_w(reg_w),
    .we_m(we_m),
    .we_w(we_w),
    .forward_sel(fwd_src2)
);

always_comb begin
    o_src1 = i_src1;
    case (fwd_src1)
        MEM_EXC: o_src1 = mem_val;
        WB_EXC:  o_src1 = wb_val;
        default: o_src1 = i_src1;
    endcase

    o_src2 = i_src2;
    case (fwd_src2)
        MEM_EXC: o_src2 = mem_val;
        WB_EXC:  o_src2 = wb_val;
        default: o_src2 = i_src2;
    endcase
end

endmodule
