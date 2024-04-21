module alu (
    input [31:0] data1,
    input [31:0] data2,
    input [3:0] aluSel,
    output wire [31:0] alu_out
);

assign alu_out = f(data1, data2, aluSel);

    // Combinational
function [31:0] f(input [31:0] data1, input [31:0] data2, input [3:0] aluSel);
        case (aluSel)
            4'b0000: f = $signed(data1) + $signed(data2); // Addition
            4'b0001: f = $signed(data1) - $signed(data2); // Subtraction
            4'b1110: f = data1 & data2; // Bitwise AND
            4'b1100: f = data1 | data2; // Bitwise OR
            4'b1000: f = data1 ^ data2; // Bitwise XOR
            4'b0010: f = data1 << data2; // Shift left (logical shift)
            4'b1010: f = data1 >> data2; // Shift right (logical shift)
            4'b1011: f = data1 >>> data2; // Shift right (arithmetic shift)
            // I_TYPE
            4'b0011: f = data1 << data2[4:0]; // Shift left Immediate (logical shift)
            4'b0111: f = data1 >> data2[4:0]; // Shift right Immediate (logical shift)
            4'b1101: f = data1 >>> data2[4:0]; // Shift right Immediate (arithmetic shift)

            4'b0100: f = ($signed(data1) < $signed(data2)) ? 32'h1 : 32'h0; // Set if less than
            4'b0110: f = ($unsigned(data1) < $unsigned(data2)) ? 32'h1 : 32'h0; // SLTU Set if less than unsigned
            4'b1111: f = data2; // lui, ecall dont do anything
            default: f = 32'h0; // Default behavior (e.g., for unknown operations)
        endcase
endfunction

endmodule

// aluSel Generation
module alu_op_decode (
    input wire [6:0] opcode,
    input wire [2:0] funct3,
    wire inst30,
    output [3:0] aluSel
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
                E_CALL = 7'b1110011;

assign aluSel = f(opcode);

function [3:0] f(input [6:0] opcode);
    case (opcode)
        R_TYPE: begin
            if (inst30) f = ({funct3, 1'b1}); // ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND
            else f = ({funct3, 1'b0});
        end
        I_TYPE: begin
            if(funct3 == 3'b101) f = inst30 ? 4'b1101 : 4'b0111;
            else if(funct3 == 3'b001) f = {funct3, 1'b1};
            else f = ({funct3, 1'b0});

        end
        I_TYPE_2: f = 0; // ADD -> lb, lh, lw, lbu, lhu
        S_TYPE: f = 0; // ADD -> sw
        B_TYPE: f = 0; // ADD -> Pc = PC + Imm 
        U_TYPE: f = 4'b1111; // lui
        U_TYPE_2: f = 0; // auipc -> imm << 12 is done already for us in decode
        J_TYPE, JALR: f = 0; // ADD -> jal, jalr
        E_CALL: f = 4'b1111; // ALU operation 0 for ECALL (system call) instructions
        default: f = 4'b000; // Default to ALU operation 0 for unknown instructions
    endcase
endfunction

endmodule