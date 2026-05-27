module sram_8x8 (
    input              clk,
    input              we,
    input              re,
    input      [2:0]   addr,
    input      [7:0]   din,
    output reg [7:0]   dout
);

    // 8 locations x 8 bits memory array
    reg [7:0] mem [0:7];

    // Synchronous write and synchronous read
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= din;
        end

        if (re) begin
            dout <= mem[addr];
        end
    end

endmodule