import cpu_pkg::*;

module pc(
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        branch_taken,
    input  logic        jump,
    input  control_t    fetch_ctrl,
    input  logic [31:0] branch_target,
    output logic [31:0] pc
);

always_ff @(posedge clk) begin
    if (rst)
        pc <= 32'd0;
    else if (branch_taken || jump)
        pc <= branch_target;
    else if (fetch_ctrl.pc_en && !stall)
        pc <= pc + 32'd4;
end

endmodule
