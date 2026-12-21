package cpu_pkg;

typedef enum logic [1:0] {
    NO_BYPASS = 2'b00,
    MEM_EXC   = 2'b01,
    WB_EXC    = 2'b10,
    EXC_EXC   = 2'b11
} forward_t;

typedef enum logic [1:0] {
    BYTE = 2'b11,
    HALF = 2'b10,
    WORD = 2'b00
} data_t;

typedef enum logic [1:0] {
    WB_ALU  = 2'b00,
    WB_LOAD = 2'b01,
    WB_PC4  = 2'b10
} wb_sel_t;

typedef enum logic[3:0] {
    ALU_ADD,
    ALU_SUB,
    ALU_SLL,
    ALU_SLT,
    ALU_SLTU,
    ALU_XOR,
    ALU_SRL,
    ALU_OR,
    ALU_AND
}alu_op_t;

typedef struct packed {
    logic       we_a;
    logic       pc_en;
    logic       load_en;
    logic       isbranch;
    logic       jump;
    logic       we_b;
    data_t      mem_type;
    logic       sign_extend;
    logic [2:0] func3;
    logic [3:0] func4;
    logic       wb;
    wb_sel_t    wb_sel;
    logic       uses_rs1;
    logic       uses_rs2;
    logic       src1;
    logic       src2;
} control_t;

localparam control_t NOP_ctrl = '0;





function automatic control_t make_fetch_ctrl();
    control_t value;
    value = '0;
    value.pc_en = 1'b1;
    return value;
endfunction

localparam control_t FETCH_ctrl = make_fetch_ctrl();

endpackage
