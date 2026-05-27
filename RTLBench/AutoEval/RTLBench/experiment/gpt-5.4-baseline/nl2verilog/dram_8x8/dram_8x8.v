module dram_8x8 (
    input  wire       clk,      // System clock
    input  wire       we,       // Write enable
    input  wire       re,       // Read enable
    input  wire [2:0] addr,     // 3-bit address for 8 locations
    input  wire [7:0] din,      // 8-bit write data
    output reg  [7:0] dout      // 8-bit read data
);

    // 8 x 8-bit memory array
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