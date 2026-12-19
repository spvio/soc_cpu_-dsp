import cpu_pkg::*;


/* */

module forward(
    input  logic[4:0] reg_src
    input  logic[4:0] reg_e, //register    EX/EX
    input  logic[4:0] reg_m, //register    MEM/WB
    input  logic we_e,        //write or read
    input  logic we_m,
    input  logic we_wb,
    input  logic[4:0] reg_w,  //register   WB/EX
    output forward_t FORWARD
);



    always_comb begin
        FORWARD = NO_BYPASS;
        if (reg_src != 5'd0) begin
            if      (we_e  && (reg_src == reg_e)) FORWARD = EXC_EXC;
            else if (we_m  && (reg_src == reg_m)) FORWARD = MEM_EXC;
            else if (we_wb && (reg_src == reg_w)) FORWARD = WB_EXC;
        end
    end

endmodule 