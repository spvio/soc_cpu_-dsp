`timescale 1ns/1ps
import cpu_pkg::*;
//last 2 bytes are byte on bus



//little endian 
module BRAM #(
    parameter INIT_FILE = ""
)(
    input  logic        clk,
    input  logic        stall,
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

initial begin
    if (INIT_FILE != "")
        $readmemh(INIT_FILE, memory);
end

//Port A(fetch)
always_ff @(posedge clk) begin
    if(we_a) begin 
        memory[addr_a[11:2]] <= w_data_a;
    end
    if(!stall) begin
        rd_data_a <= memory[addr_a[11:2]];
    end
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

module memory #(
    parameter INIT_FILE = ""
)(
    input  logic        clk,
    input  logic        stall,
    input  logic [31:0] pc,
    input  logic [31:0] data_address,
    input  logic [31:0] receive_address,
    input  logic [31:0] store_data,
    input  control_t    request_ctrl,
    input  control_t    receive_ctrl,
    output logic [31:0] ir,
    output logic [31:0] load_data
);

logic [31:0] rd_data_b;
logic [31:0] w_data_b;
logic [3:0]  byte_en;

BRAM #(
    .INIT_FILE(INIT_FILE)
) bram_inst(
    .clk(clk),
    .stall(stall),
    .we_a(request_ctrl.we_a),
    .we_b(request_ctrl.we_b),
    .addr_a(pc[11:0]),
    .addr_b(data_address[11:0]),
    .w_data_a(32'd0),
    .w_data_b(w_data_b),
    .byte_en(byte_en),
    .rd_data_a(ir),
    .rd_data_b(rd_data_b)
);

LSU lsu_inst(
    .rd_data_b(rd_data_b),
    .st_addr(data_address),
    .st_data(store_data),
    .sign_extend(receive_ctrl.sign_extend),
    .st_type(request_ctrl.mem_type),
    .ld_type(receive_ctrl.mem_type),
    .ld_addr(receive_address[1:0]),
    .w_data_b(w_data_b),
    .ld_data(load_data),
    .byte_en(byte_en)
);

endmodule
