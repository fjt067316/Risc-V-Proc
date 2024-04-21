module decoder #()
(
    input wire clock,
    input wire [31:0] insn,
    output wire [6:0] D_OPCODE,
    output wire [4:0] D_RD,
    output wire [4:0] D_RS1,
    output wire [4:0] D_RS2,
    output wire [2:0] D_FUNCT3,
    output wire [6:0] D_FUNCT7,
    output wire [31:0] D_IMM,
    output wire [4:0] D_SHAMT
);

localparam [6:0]R_TYPE  = 7'b0110011,
                I_TYPE  = 7'b0010011,
                I_TYPE_2 = 7'b0000011,
                S_TYPE = 7'b0100011,
                B_TYPE = 7'b1100011,
                U_TYPE = 7'b0110111,
                U_TYPE_2 = 7'b0010111,
                J_TYPE = 7'b1101111,
                JALR = 7'b1100111,
                E_CALL = 7'b1110011,

                STORE   = 7'b0100011,
                LOAD    = 7'b0000011,
                BRANCH  = 7'b1100011,
                JAL     = 7'b1101111,
                AUIPC   = 7'b0010111,
                LUI     = 7'b0110111;

wire [6:0] opcode = insn[6:0];
assign D_OPCODE = opcode;

assign D_RD = (opcode == S_TYPE || opcode == B_TYPE) ? 5'b0 : insn[11:7];
assign D_FUNCT3 = insn[14:12];
assign D_FUNCT7 = insn[31:25];
assign D_IMM = ((opcode == I_TYPE) || (opcode == I_TYPE_2) || (opcode == E_CALL) || (opcode == JALR)) ? {{20{insn[31]}},insn[31:20]} :
                (opcode == S_TYPE) ? { {20{insn[31]}}, insn[31:25], insn[11:7] } :
                (opcode == B_TYPE) ? {{19{insn[31]}} ,insn[31], insn[7], insn[30:25], insn[11:8], 1'b0} :
                ((opcode == U_TYPE) || (opcode == U_TYPE_2)) ? {insn[31:12], 12'b0} : 
                (opcode == J_TYPE) ? {{11{insn[31]}}, insn[31], insn[19:12], insn[20], insn[30:21], 1'b0} : 0;
assign D_RS1 = insn[19:15];
assign D_RS2 = insn[24:20];
assign D_SHAMT = insn[24:20];


endmodule