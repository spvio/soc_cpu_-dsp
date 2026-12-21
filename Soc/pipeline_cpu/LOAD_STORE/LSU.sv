//assume all access are aligned
import cpu_pkg::*;



//unit to handle parsing of data.. sign extend...etc 
module LSU(
    input  logic[31:0] rd_data_b,   //bus
    input  logic[31:0] st_addr,
    input  logic[31:0] st_data,
    input  logic sign_extend,
    //input  logic[1:0]  byte_en,     //byte enable 
    input  logic[1:0]  st_type,    
    input  logic[1:0]  ld_type, 
    input  logic[1:0]  ld_addr,       
    output logic[31:0] w_data_b,   //bus
    output logic[31:0] ld_data,
    output logic[3:0]  byte_en
);


//EXEC...
always_comb begin : BYTE_ENABLE
    byte_en = 4'b0000;

    unique case (st_type)

        BYTE: begin
            unique case (st_addr[1:0])
                2'b00: byte_en[0] = 1'b1;
                2'b01: byte_en[1] = 1'b1;
                2'b10: byte_en[2] = 1'b1;
                2'b11: byte_en[3] = 1'b1;
            endcase
        end

        HALF: begin
            unique case (st_addr[1])
                1'b0: byte_en = 4'b0011;
                1'b1: byte_en = 4'b1100;
            endcase
        end

        WORD: begin
            byte_en = 4'b1111;
        end

        default: byte_en = 4'b0000;

    endcase
end


/*---------------*/

logic [15:0] half_sel;
logic [7:0]  byte_sel;

// Select halfword
assign half_sel = ld_addr[1] ?
                  rd_data_b[31:16] :
                  rd_data_b[15:0];

// Select byte
assign byte_sel = ld_addr[0] ?
                  half_sel[15:8] :
                  half_sel[7:0];

always_comb begin : LOAD_EXTEND
    unique case (ld_type)

        BYTE: ld_data = {
            {24{sign_extend & byte_sel[7]}},
            byte_sel
        };

        HALF: ld_data = {
            {16{sign_extend & half_sel[15]}},
            half_sel
        };

        WORD: ld_data = rd_data_b;

        default: ld_data = '0;

    endcase
end






/*----------*/

always_comb begin : STORE
    w_data_b = 32'h0;
    case(st_type)
        BYTE:   w_data_b = {4{st_data[7:0]}};
        HALF:   w_data_b = {2{st_data[15:0]}};
        WORD:   w_data_b = st_data;
    endcase

end


endmodule 

/*--mux--*/

module mux4_2(
    input  logic[7:0] x,
    input  logic[7:0] y,
    input  logic[7:0] z,
    input  logic[7:0] p,
    input  logic[1:0] ss,
    output logic[7:0] out
 );


always@(*) 
    case(ss) 
        2'b00: out = x;
        2'b01: out = y;
        2'b10: out = z;
        2'b11: out = p;
    endcase

endmodule 
