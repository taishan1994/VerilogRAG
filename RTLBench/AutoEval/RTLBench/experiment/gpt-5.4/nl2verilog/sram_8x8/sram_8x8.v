module sram_8x8 (
    input             clk,   // Clock
    input             we,    // Write enable
    input             re,    // Read enable
    input      [2:0]  addr,  // 3-bit address
    input      [7:0]  din,   // 8-bit write data
    output reg [7:0]  dout   // 8-bit read data
);

    // 8 words x 8 bits memory array
    reg [7:0] mem [0:7];

    // Synchronous read and write operations
    always @(posedge clk) begin
        // Write operation
        if (we) begin
            mem[addr] <= din;
        end

        // Read operation
        if (re) begin
            dout <= mem[addr];
        end
    end

endmodule