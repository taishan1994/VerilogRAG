module sram_8x8 (
    input              clk,
    input              we,
    input              re,
    input      [2:0]   addr,
    input      [7:0]   din,
    output reg [7:0]   dout
);

    // 8 words x 8 bits memory array
    reg [7:0] mem [0:7];

    always @(posedge clk) begin
        // Synchronous write
        if (we) begin
            mem[addr] <= din;
        end

        // Synchronous read
        if (re) begin
            dout <= mem[addr];
        end
    end

endmodule