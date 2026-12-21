

/*-------
load dependency 
ld
add 
-occurs in decode stage


*/

module harzards(
    input  logic[4:0] src1,
    input  logic[4:0] src2,
    input  logic we_e,
    input  logic load_en,
    input  logic[4:0] reg_e,
    input  logic uses_rs1,
    input  logic uses_rs2,
    output logic stall
);


always_comb begin 
stall = 1'b0;
if(reg_e != 0 && we_e && load_en) begin
    if(uses_rs1 && (src1 == reg_e))      stall = 1'b1;
    else if(uses_rs2 && (src2 == reg_e)) stall = 1'b1;
end 
end

endmodule
