import cpu_pkg::*;

module forward(
    input  logic [4:0] reg_src,
    input  logic [4:0] reg_m,
    input  logic [4:0] reg_w,
    input  logic       we_m,
    input  logic       we_w,
    output forward_t   forward_sel
);

always_comb begin
    forward_sel = NO_BYPASS;
    if (reg_src != 5'd0) begin
        if (we_m && (reg_src == reg_m))
            forward_sel = MEM_EXC;
        else if (we_w && (reg_src == reg_w))
            forward_sel = WB_EXC;
    end
end

endmodule
