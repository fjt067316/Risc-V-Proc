/* Your Code Below! Enable the following define's
 * and replace ??? with actual wires */
// ----- signals -----
// You will also need to define PC properly
`define F_PC                pc_inst
`define F_INSN              F_INSN

`define D_PC                D_PC
`define D_OPCODE            D_OPCODE
`define D_RD                D_RD
`define D_RS1               D_RS1
`define D_RS2               D_RS2
`define D_FUNCT3            D_FUNCT3
`define D_FUNCT7            D_FUNCT7
`define D_IMM               D_IMM
`define D_SHAMT             D_SHAMT

`define R_WRITE_ENABLE      write_enable
`define R_WRITE_DESTINATION WB_RD
`define R_WRITE_DATA        WB_data
`define R_READ_RS1          D_RS1
`define R_READ_RS2          D_RS2
`define R_READ_RS1_DATA     E_RS1_DATA
`define R_READ_RS2_DATA     E_RS2_DATA

`define E_PC                E_PC
`define E_ALU_RES           alu_out
`define E_BR_TAKEN          BrTaken

`define M_PC                M_PC
`define M_ADDRESS           M_ALU_OUT
`define M_RW                dmem_rw
`define M_SIZE_ENCODED      access_size
`define M_DATA              Mem_Data_to_write

`define W_PC                WB_PC
`define W_ENABLE            write_enable
`define W_DESTINATION       WB_RD
`define W_DATA              WB_data

`define IMEMORY             imemory_0
`define DMEMORY             data_memory

// ----- signals -----

// ----- design -----
`define TOP_MODULE                 pd
// ----- design -----
