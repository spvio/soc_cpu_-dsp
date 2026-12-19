`timescale 1ns/1ps
//last 2 bytes are byte on bus



//little endian 
module BRAM(
    input  logic        clk,
    input  logic        we_a, //write enable port a
    input  logic        we_b, //write enable port b
    input  logic[11:0]  addr_a,
    input  logic[11:0]  addr_b,
    input  logic[31:0]  w_data_a, //write data a
    input  logic[31:0]  w_data_b, //write data b
    input  logic[3:0]   byte_en,  //byte enable
    output logic[31:0]  rd_data_a,
    output logic[31:0]  rd_data_b   //essentially MDR
);

//4Kib = 2^2 * 2^10 = 2^12
//block ram 
(* ram_style = "block" *)  
logic [31:0] memory [0:1023];

//Port A(fetch)
always_ff @(posedge clk) begin
    if(we_a) begin 
        memory[addr_a[11:2]] <= w_data_a;
    end
    rd_data_a <= memory[addr_a[11:2]];
end

//Port B(load/store)
always_ff @(posedge clk) begin
    if(we_b) begin 
        if(byte_en[0]) memory[addr_b[11:2]][7:0]   <= w_data_b[7:0];
        if(byte_en[1]) memory[addr_b[11:2]][15:8]  <= w_data_b[15:8];
        if(byte_en[2]) memory[addr_b[11:2]][23:16] <= w_data_b[23:16];
        if(byte_en[3]) memory[addr_b[11:2]][31:24] <= w_data_b[31:24];
    end
    rd_data_b <= memory[addr_b[11:2]];
end




endmodule 
