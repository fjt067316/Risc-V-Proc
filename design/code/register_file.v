module register_file
(
    input wire clock,
    input wire [4:0] addr_rs1,
    input wire [4:0] addr_rs2,
    input wire [4:0] addr_rd,
    input wire [31:0] data_rd,
    input wire send_nop,
    output wire [31:0] data_rs1,
    output wire [31:0] data_rs2,
    input wire write_enable
);
    reg [31:0] d1, d2;
    reg nop_pipe;

    (* ram_style = "block" *) reg [31:0] registers[31:0]; // Define the register file as an array
    
    integer i;

    initial begin        
        for (i = 0; i < 32; i = i + 1) begin
            registers[i] = 32'b0;
        end
        // Initialize the stack pointer (x2) to 32'h01000000 + MEM_DEPTH
        registers[2] = 32'h01000000 + `MEM_DEPTH;
    end

    wire we = write_enable && addr_rd != 5'b0;

    always @(posedge clock) begin
        // $display(registers[3]); // rv32ui success reg
        // $display(registers[10]); // simple program usccess reg
        if(we) begin
            registers[addr_rd] <= data_rd;
        end
        d1 <= registers[addr_rs1];
        d2 <= registers[addr_rs2];
        nop_pipe <= send_nop;
    end

    assign data_rs1 = (nop_pipe) ? 32'h0 : d1;
    assign data_rs2 = (nop_pipe) ? 32'h0 : d2;


endmodule
