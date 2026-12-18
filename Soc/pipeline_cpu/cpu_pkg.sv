
package cpu_pkg;


typedef struct packed {
    logic r_w, //read || write
    logic wb,
    logic src1, 
    logic src2,
} control_t;

typedef enum logic[1:0] {
    MEM_EXC = 2'b00;
    WB_EXC  = 2'b01;
    EXC_EXC = 2'b11;
}forward_t;


typedef enum logic[1:0] {
    BYTE = 2'b11;
    HALF = 2'b10;
    WORD = 2'b00;
}data_t;

endpackage 