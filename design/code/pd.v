module pd(
  input clock,
  input reset
);

localparam [6:0]R_TYPE  = 7'b0110011,
                I_TYPE  = 7'b0010011,
                I_TYPE_2 = 7'b0000011,
                LOAD_TYPE = 7'b0000011,
                S_TYPE = 7'b0100011,
                B_TYPE = 7'b1100011,
                U_TYPE = 7'b0110111,
                U_TYPE_2 = 7'b0010111,
                J_TYPE = 7'b1101111,
                JAL     = 7'b1101111,
                AUIPC   = 7'b0010111,
                JALR = 7'b1100111,
                LUI     = 7'b0110111;


// *************
// INSN FETCH STAGE 
// *************
reg [31:0] pc_inst; 
wire [31:0] F_INSN, data_in;

reg [31:0] D_PC;

wire [6:0] D_OPCODE;
wire [4:0] D_RD; // 5-bit register destination field
wire [4:0] D_RS1; // 5-bit source register 1 field
wire [4:0] D_RS2; // 5-bit source register 2 field
wire [2:0] D_FUNCT3; // 3-bit function code field
wire [6:0] D_FUNCT7; // 7-bit function code field (for some instructions)
wire [31:0] D_IMM; // 32-bit immediate field
wire [4:0] D_SHAMT; // 5-bit shift amount field (for shift instructions)
wire [31:0] D_RS1_DATA, D_RS2_DATA; // data_rs1;

reg [31:0] E_PC;
reg [31:0] E_INSN;
reg [6:0] E_OPCODE;
reg [4:0] E_RD; 
reg [4:0] E_RS1; 
reg [4:0] E_RS2; 
reg [2:0] E_FUNCT3; 
reg [6:0] E_FUNCT7; 
reg [31:0] E_IMM; 
reg [4:0] E_SHAMT; 
wire [31:0] E_RS1_DATA; // = (BrTaken || stall_hazard) ? 32'b0 : D_RS1_DATA;
wire [31:0] E_RS2_DATA; // = (BrTaken || stall_hazard) ? 32'b0 : D_RS2_DATA;

reg [31:0] M_ALU_OUT;

reg [31:0] M_ALU_DELAY_PIPE;
reg [31:0] M_PC_DELAY_PIPE;

reg [31:0] M_PC;
reg [31:0] M_INSN;
reg [6:0] M_OPCODE;
reg [4:0] M_RD; 
reg [4:0] M_RS1; 
reg [4:0] M_RS2; 
reg [2:0] M_FUNCT3; 
reg [6:0] M_FUNCT7; 
reg [31:0] M_IMM; 
reg [4:0] M_SHAMT; 
reg [31:0] M_RS2_DATA;

wire rw;
wire [31:0] pc_with_branch;

reg [4:0] WB_RD;
reg [31:0] WB_PC;
reg [31:0] WB_INSN;
reg [6:0] WB_OPCODE;
wire [31:0] WB_data;

// assign pc_with_branch = BrTaken ? alu_out : pc_inst+4; // br taken needs to be resolved during execute stage

initial begin 
    pc_inst = 32'h01000000;
    // D_INSN = 32'b0;
    D_PC = 32'b0;
    // D_OPCODE = 7'b0;
    // D_RD = 5'b0;
    // D_RS1 = 5'b0;
    // D_RS2 = 5'b0;
    // D_FUNCT3 = 3'b0;
    // D_FUNCT7 = 7'b0;
    // D_IMM = 32'b0;
    // D_SHAMT = 5'b0;
    // D_RS1_DATA = 32'b0;
    // D_RS2_DATA = 32'b0;

    E_PC = 32'b0;
    E_OPCODE = 7'b0010011;
    E_INSN = {25'b0, 7'b0010011};
    E_RD = 5'b0;
    E_RS1 = 5'b0;
    E_RS2 = 5'b0;
    E_FUNCT3 = 3'b0;
    E_FUNCT7 = 7'b0;
    E_IMM = 32'b0;
    E_SHAMT = 5'b0;
    // E_RS1_DATA = 32'b0;
    // E_RS2_DATA = 32'b0;

    M_ALU_OUT = 32'b0;
    M_PC = 32'b0;
    M_INSN = {25'b0, 7'b0010011};
    M_OPCODE = 7'b0010011;
    M_RD = 5'b0;
    M_RS1 = 5'b0;
    M_RS2 = 5'b0;
    M_FUNCT3 = 3'b0;
    M_FUNCT7 = 7'b0;
    M_IMM = 32'b0;
    M_SHAMT = 5'b0;
    M_RS2_DATA = 32'b0;

    WB_RD = 5'b0;
    WB_PC = 32'b0;
    WB_INSN = {25'b0, 7'b0010011};
    WB_OPCODE = 7'b0010011;
end

wire en = (stall_hazard || BrTaken) && (!reset) ? 0 : 1;


wire [31:0] alu_out;
wire [3:0] aluSel;
// STALL LOGIC
wire stall_hazard = ((E_OPCODE == LOAD_TYPE && ((D_RS1 == E_RD) || (D_RS2 == E_RD && (D_OPCODE != S_TYPE) ))) || ((WB_RD == D_RS1  || WB_RD == D_RS2 ) && write_enable && WB_RD != 5'b0) ) ? 1 : 0;

wire write_enable = (WB_OPCODE == R_TYPE || WB_OPCODE == I_TYPE || WB_OPCODE == I_TYPE_2 || WB_OPCODE == JAL || WB_OPCODE == JALR || WB_OPCODE == U_TYPE || WB_OPCODE == U_TYPE_2) && (WB_OPCODE != 7'b0 && WB_PC != 32'b0) ? 1 : 0;

// Branch Compare
wire BrEq, BrLT, BrUn, BrTaken;

// Branch comp forwarding
wire [31:0] Branch_RS1 = (E_OPCODE == B_TYPE && (M_RD == E_RS1)) ? M_ALU_OUT :  // mx
                  (E_OPCODE == B_TYPE && (WB_RD == E_RS1)) ? WB_data : E_RS1_DATA;  // wx

wire [31:0] Branch_RS2 = (E_OPCODE == B_TYPE && (M_RD == E_RS2)) ? M_ALU_OUT :  // mx 
                  (E_OPCODE == B_TYPE && (WB_RD == E_RS2)) ? WB_data : E_RS2_DATA;  // wx

assign BrUn = (E_OPCODE == B_TYPE && (E_FUNCT3 == 3'b110 || E_FUNCT3 == 3'b111)) ? 1 : 0;
assign BrEq = (BrUn == 1'b1) ? ($unsigned(Branch_RS1) == $unsigned(Branch_RS2)) : ($signed(Branch_RS1) == $signed(Branch_RS2)) ;
assign BrLT = (BrUn == 1'b1) ? ($unsigned(Branch_RS1) < $unsigned(Branch_RS2)) : ($signed(Branch_RS1) < $signed(Branch_RS2));

assign BrTaken = (E_PC == 32'b0) ? 0 : 
                (E_OPCODE == JAL || E_OPCODE == JALR ) ? 1 :
                (E_OPCODE == AUIPC) ? 0 :
                (E_OPCODE != B_TYPE) ? 0 :
                (E_FUNCT3 == 0) ? BrEq :
                (E_FUNCT3 == 3'b001) ? !BrEq :
                (E_FUNCT3 == 3'b100 || E_FUNCT3 == 3'b110) ? BrLT : 
                (E_FUNCT3 == 3'b101 || E_FUNCT3 == 3'b111) ? !BrLT : 0;
                 
// ALU
wire ASel = (E_OPCODE == AUIPC || E_OPCODE == JAL || E_OPCODE == B_TYPE) ? 1 : 0;
wire BSel = (E_OPCODE == I_TYPE || E_OPCODE == I_TYPE_2 || E_OPCODE == B_TYPE || E_OPCODE == JAL || E_OPCODE == JALR || E_OPCODE == S_TYPE || E_OPCODE == U_TYPE || E_OPCODE == U_TYPE_2) ? 1 : 0; // BSel = 1 if Immediate is used

wire MX_EN_A = (E_RS1 == M_RD && E_RS1 != 5'b0) ? 1 : 0; // wire to enable MX data forwarding
wire WX_EN_A = (E_RS1 == WB_RD && E_RS1 != 5'b0 && write_enable) ? 1 : 0; // for data1 ie pass rs1 back

wire MX_EN_B = (E_RS2 == M_RD && E_RS2 != 5'b0) ? 1 : 0; // wire to enable WX data forwarding
wire WX_EN_B = (E_RS2 == WB_RD && E_RS2 != 5'b0 && write_enable) ? 1 : 0; // for data1 ie pass rs1 back

wire [31:0] data1 = ASel ? E_PC :  
                    MX_EN_A ? M_ALU_OUT : // forward MX if we can 
                    WX_EN_A ? WB_data : // pass back WB data ie the correct value of E_RS1
                    E_RS1_DATA; 

wire [31:0] data2 = BSel ? E_IMM : 
                    MX_EN_B ? M_ALU_OUT : // forward MX if we can 
                    WX_EN_B ? WB_data :   // forward WX
                    E_RS2_DATA; 

wire [31:0] rs2_data_to_mem = MX_EN_B ? M_ALU_OUT : // forward MX if we can 
                              WX_EN_B ? WB_data :   // forward WX
                              E_RS2_DATA; 



wire WM_EN = (WB_RD == M_RS2) ? 1 : 0; // load then store hazard

wire [31:0] Mem_Data_to_write = WM_EN ? WB_data : M_RS2_DATA;

wire dmem_rw = (M_OPCODE == S_TYPE) ? 1 : 0; // read = 0 write = 1
wire [31:0] dmem_out;
wire [1:0] access_size = M_FUNCT3[1:0]; // byte, halfword, word

wire [31:0] D_INSN = BrTaken ? {25'b0, 7'b0010011} : F_INSN;

imemory imemory_0 (
  .clock(clock),
  .read_write(rw),
  .address(pc_inst),
  .data_in(data_in),
  .data_out(F_INSN),
  .enable(en)
);

decoder inst_decoder (
  .clock(clock),
  .insn(D_INSN), // Only input
  .D_OPCODE(D_OPCODE),
  .D_RD(D_RD),
  .D_RS1(D_RS1),
  .D_RS2(D_RS2),
  .D_FUNCT3(D_FUNCT3),
  .D_FUNCT7(D_FUNCT7),
  .D_IMM(D_IMM),
  .D_SHAMT(D_SHAMT)
);


register_file reg_file (
    .clock(clock),
    .addr_rs1(D_RS1),
    .addr_rs2(D_RS2),
    .addr_rd(WB_RD),
    .data_rd(WB_data),
    .send_nop(stall_hazard),
    .data_rs1(E_RS1_DATA),
    .data_rs2(E_RS2_DATA),
    .write_enable(write_enable)
);


alu_op_decode get_alu_sel (
    .opcode(E_OPCODE),
    .funct3(E_FUNCT3),
    .inst30(E_INSN[30]),
    .aluSel(aluSel)
);
// Instantiate the ALU module and connect its ports
alu alu_inst (
    .data1(data1), // pc for jal, rs1 for jalr
    .data2(data2), // imm for jal and jalr
    .aluSel(aluSel),
    .alu_out(alu_out)
);


dmemory data_memory (
    .clock(clock),
    .address(M_ALU_OUT),
    .data_in(Mem_Data_to_write),
    .access_size(access_size),
    .read_write(dmem_rw),
    .data_out(dmem_out)
);

// Write Back Stage
wire [1:0] wb_sel = get_wb_sel(WB_OPCODE);

function [1:0] get_wb_sel(input [6:0] opcode);
        case (opcode)
            LOAD_TYPE: get_wb_sel = 2'b00; // write memory data to reg
            JAL, JALR: get_wb_sel = 2'b10; // write PC+4 to reg
            default: get_wb_sel = 2'b01; // Default to using alu
        endcase
endfunction


assign WB_data = (wb_sel == 2'b00) ? dmem_out : 
                  (wb_sel == 2'b01) ? M_ALU_DELAY_PIPE :
                  (wb_sel == 2'b10) ? M_PC_DELAY_PIPE + 4 : M_ALU_DELAY_PIPE;




always @(posedge clock) begin
    if (reset) begin
        pc_inst <= 32'h01000000; // Default value
        // D_INSN <= 32'b0;
        D_PC <= 32'b0;
        // D_OPCODE <= 7'b0;
        // D_RD <= 5'b0;
        // D_RS1 <= 5'b0;
        // D_RS2 <= 5'b0;
        // D_FUNCT3 <= 3'b0;
        // D_FUNCT7 <= 7'b0;
        // D_IMM <= 32'b0;
        // D_SHAMT <= 5'b0;
        // D_RS1_DATA <= 32'b0;
        // D_RS2_DATA <= 32'b0;

        E_PC <= 32'b0;
        E_OPCODE <= 7'b0010011;
        E_INSN <= {25'b0, 7'b0010011};
        E_RD <= 5'b0;
        E_RS1 <= 5'b0;
        E_RS2 <= 5'b0;
        E_FUNCT3 <= 3'b0;
        E_FUNCT7 <= 7'b0;
        E_IMM <= 32'b0;
        E_SHAMT <= 5'b0;
        // E_RS1_DATA <= 32'b0;
        // E_RS2_DATA <= 32'b0;

        M_ALU_OUT <= 32'b0;
        M_ALU_DELAY_PIPE <= 32'b0;
        M_PC_DELAY_PIPE <= 32'b0;

        M_PC <= 32'b0;
        M_INSN <= {25'b0, 7'b0010011};
        M_OPCODE <= 7'b0010011;
        M_RD <= 5'b0;
        M_RS1 <= 5'b0;
        M_RS2 <= 5'b0;
        M_FUNCT3 <= 3'b0;
        M_FUNCT7 <= 7'b0;
        M_IMM <= 32'b0;
        M_SHAMT <= 5'b0;
        M_RS2_DATA <= 32'b0;

        WB_RD <= 5'b0;
        WB_PC <= 32'b0;
        WB_INSN <= {25'b0, 7'b0010011};
        WB_OPCODE <= 7'b0010011;
    end else begin
        if(BrTaken) begin // flush fetch stage insn if branch taken
          pc_inst <= alu_out;

          // D_INSN <= {25'b0, 7'b0010011};
          D_PC <= 32'b0;

          E_PC <= 32'b0;
          E_INSN <= {25'b0, 7'b0010011};
          E_OPCODE <= 7'b0010011; // addi
          // E_RS1_DATA <= 32'b0;
          // E_RS2_DATA <= 32'b0;
          E_RS1 <= 5'b00000;  // HOPEFULYY CORRECT 
          E_RS2 <= 5'b00000;  // HOPEFULYY CORRECT 
          E_RD <= 5'b00000;
          E_FUNCT3 <= 3'b000;
          E_FUNCT7 <= 7'b0000000;
          E_IMM <= 32'b0;
          E_SHAMT <= 5'b0;
        end else if(stall_hazard) begin // stall fetch if stall hazard from decode stage
          pc_inst <= pc_inst;

          // D_INSN <= D_INSN;
          D_PC <= D_PC;

          E_PC <= 32'b0;
          E_INSN <= {25'b0, 7'b0010011};
          E_OPCODE <= 7'b0010011; // addi
          // E_RS1_DATA <= 32'b0;
          // E_RS2_DATA <= 32'b0;
          E_RS1 <= 5'b00000;  // HOPEFULYY CORRECT 
          E_RS2 <= 5'b00000;  // HOPEFULYY CORRECT 
          E_RD <= 5'b00000;
          E_FUNCT3 <= 3'b000;
          E_FUNCT7 <= 7'b0000000;
          E_IMM <= 32'b0;
          E_SHAMT <= 5'b0;
        end else begin
          // if (pc_inst == 32'b0) pc_inst <= pc_inst;
          // else pc_inst <= pc_inst+4;
          pc_inst <= pc_inst+4;
          // D_INSN <= F_INSN;
          D_PC <= pc_inst;

          E_PC <= D_PC;
          // E_INSN <= D_INSN;
          E_OPCODE <= D_OPCODE;
          // E_RS1_DATA <= D_RS1_DATA;
          // E_RS2_DATA <= D_RS2_DATA;
          E_RS1 <= D_RS1;  // HOPEFULYY CORRECT 
          E_RS2 <= D_RS2;  // HOPEFULYY CORRECT 
          E_RD <= D_RD;
          E_FUNCT3 <= D_FUNCT3;
          E_FUNCT7 <= D_FUNCT7;
          E_IMM <= D_IMM;
          E_SHAMT <= D_SHAMT;
        end

        M_PC <= E_PC;
        M_INSN <= E_INSN;
        M_OPCODE <= E_OPCODE;
        M_RD <=     E_RD;
        // M_RS1_DATA <= E_RS1_DATA; 
        M_RS2_DATA <= rs2_data_to_mem;
        M_RS1 <=    E_RS1;
        M_RS2 <=    E_RS2;
        M_FUNCT3 <= E_FUNCT3;
        M_FUNCT7 <= E_FUNCT7;
        M_IMM <= E_IMM;
        M_SHAMT <= E_SHAMT;
      
        M_ALU_OUT <= alu_out;

        M_ALU_DELAY_PIPE <= M_ALU_OUT;
        M_PC_DELAY_PIPE <= M_PC;
      
        WB_RD <= M_RD;
      
        WB_PC <= M_PC;
        WB_INSN <= M_INSN;
        WB_OPCODE <= M_OPCODE;
        // pc_inst <= stall_hazard ? pc_inst : pc_with_branch ; 
        // $display("%h Write En %b opcode %b stall ", WB_PC, write_enable, WB_OPCODE, stall_hazard);
        // $display("%h %b", WB_PC, wb_sel);
        // 0100001c OPCODE 13 f3 001 9 << 2 = 36 sel = 0011
        // $display("%h wx_en_a %b wx_en_b %b mx_en_b %b bsel %b data1 %d data2 %d alu_out %d alu_sel %b f2 %b",E_PC, WX_EN_A, WX_EN_B, MX_EN_B, BSel, data1, data2[4:0], alu_out, aluSel, E_FUNCT3 );
        // $display("Address in binary: %h", pc_inst);
    end
end

endmodule
