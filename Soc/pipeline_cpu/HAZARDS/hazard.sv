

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
    output logic stall
);


always_comb begin 
stall = 1'b0;
if(reg_e != 0) begin 
    if((src1 == reg_e) && we_e && load_en)      stall = 1'b1;
    else if((src2 == reg_e) && we_e && load_en) stall = 1'b1;
end 
end

endmodule
