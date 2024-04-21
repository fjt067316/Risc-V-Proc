module dmemory #()
(
    input wire clock,
    input wire [31:0] address,
    input wire [31:0] data_in,
    input wire [1:0] access_size,
    input wire  read_write,
    output reg [31:0] data_out
);



    reg [7:0] mem [`MEM_DEPTH + 32'h01000000 - 1:0]; // Each word is 8 bits (1 byte)
    reg [31:0] load_mem[`MEM_DEPTH-1:0];
    reg [31:0] data_out_reg;
    
    // Byte addressing and little-endian: Byte 0 is the lowest address

    // assign data_out = !read_write ? {mem[address+3], mem[address+2], mem[address+1], mem[address]} : data_out_reg;
    initial $readmemh(`MEM_PATH, load_mem);
    wire [31:0] data_out_wire = get_data_out(access_size, read_write, address, data_out_reg);

    // always @(*) begin
    //     case (access_size)
    //         2'b00: data_out = !read_write ? {24'b0, mem[address]} : data_out_reg; // Byte access
    //         2'b01: data_out = !read_write ? {16'b0, mem[address+1], mem[address]} : data_out_reg; // Half-word access
    //         2'b10: data_out = !read_write ? {mem[address+3], mem[address+2], mem[address+1], mem[address]} : data_out_reg; // Word access
    //         default: data_out = 32'b0; // Default to 32-bit zero for unknown access size
    //     endcase
    // end

    function [31:0] get_data_out;
        input [1:0] access_size;
        input read_write;
        input [31:0] address;
        input [31:0] data_out_reg;
        begin
            case (access_size)
                2'b00: get_data_out = !read_write ? {24'b0, mem[address]} : data_out_reg; // Byte access
                2'b01: get_data_out = !read_write ? {16'b0, mem[address+1], mem[address]} : data_out_reg; // Half-word access
                2'b10: get_data_out = !read_write ? {mem[address+3], mem[address+2], mem[address+1], mem[address]} : data_out_reg; // Word access
                default: get_data_out = 32'b0; // Default to 32-bit zero for unknown access size
            endcase
        end
    endfunction

    initial $readmemh(`MEM_PATH, load_mem);

    initial begin
        integer i;
        for (i = 0; i < `MEM_DEPTH; i = i + 4) begin
            mem[32'h1000000+i] = load_mem[i/4][7:0];
            mem[32'h1000000+i+1] = load_mem[i/4][15:8];
            mem[32'h1000000+i+2] = load_mem[i/4][23:16];
            mem[32'h1000000+i+3] = load_mem[i/4][31:24];
        end
    end

    // always @(posedge clock) begin // Sequential write
    //     if (read_write) begin
    //         // Write data into the memory with little-endian byte order
    //         mem[address]     <= data_in[7:0];
    //         mem[address + 1] <= data_in[15:8];
    //         mem[address + 2] <= data_in[23:16];
    //         mem[address + 3] <= data_in[31:24];
    //         data_out_reg     <= data_in[31:0]; 
    //     end
    // end
    always @(posedge clock) begin
        data_out <= data_out_wire;
        if (read_write) begin
            case (access_size)
                2'b00: begin
                    // Byte access: Write data into the memory with little-endian byte order
                    mem[address]     <= data_in[7:0];
                    mem[address + 1] <= 0; // Pad with zeros
                    mem[address + 2] <= 0;
                    mem[address + 3] <= 0;
                end
                2'b01: begin
                    // Half-word access: Write data into the memory with little-endian byte order
                    mem[address]     <= data_in[7:0];
                    mem[address + 1] <= data_in[15:8];
                    mem[address + 2] <= 0; // Pad with zeros
                    mem[address + 3] <= 0;
                end
                2'b10: begin
                    // Word access: Write data into the memory with little-endian byte order
                    mem[address]     <= data_in[7:0];
                    mem[address + 1] <= data_in[15:8];
                    mem[address + 2] <= data_in[23:16];
                    mem[address + 3] <= data_in[31:24];
                end
                default: begin
                    // Default to 32-bit write for unknown access size
                    mem[address]     <= data_in[7:0];
                    mem[address + 1] <= data_in[15:8];
                    mem[address + 2] <= data_in[23:16];
                    mem[address + 3] <= data_in[31:24];
                end
            endcase
            data_out_reg <= data_in[31:0]; 
        end
    end

endmodule
