module fwd_network(
    input clk,
    input logic[31:0] i_src1,
    input logic[31:0] i_src2,


    input logic[31:0] exc_val
    input logic[31:0] mem_val
    input logic[31:0] wb_val


    //forward module
    input  logic[4:0] reg_src1,
    input  logic[4:0] reg_src2,
    input  logic[4:0] reg_e, 
    input  logic[4:0] reg_m,        
    input  logic[4:0] reg_w,

    output logic[31:0] o_src1,
    output logic[31:0] o_src2
);



forward_t fwd_src1_d;
forward_t fwd_src2_d;
forward_t fwd_src1_e;
forward_t fwd_src2_e;

forward src1(.reg_src(reg_src1), .reg_e(reg_e), .reg_m(reg_m), .r_w(r_w), .reg_w(reg_w), .FORWARD(fwd_src1_d));
forward src2(.reg_src(reg_src2), .reg_e(reg_e), .reg_m(reg_m), .r_w(r_w), .reg_w(reg_w), .FORWARD(fwd_src2_d));


/*3-1 MUX* SRC-Selection operates in EX*/
always_comb begin 
    o_src1 = i_src1;
    case(fwd_src1_e)
        EXC_EXC: o_src1 = exc_val;
        EXC_MEM: o_src1 = mem_val;
        EXC_WB:  o_src1 = wb_finalval;
    endcase


    o_src2 = i_src2;
    case(fwd_src2_e)
        EXC_EXC: o_src2 = exc_val;
        EXC_MEM: o_src2 = mem_val;
        EXC_WB:  o_src2 = wb_finalval;
    endcase
end



/*pipeline FORWARD_t*/
always_ff@(posedge clk) begin 
    fwd_src1_e  <= fwd_src1_d;
    fwd_src2_e  <= fwd_src2_d;
    wb_finalval <= wb_val;
end



endmodule 



