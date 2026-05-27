module dram_8x8 (
    input            clk,
    input            we,
    input            re,
    input      [2:0] addr,
    input      [7:0] din,
    output reg [7:0] dout
);

    // 8 locations, each 8 bits wide
    reg [7:0] mem [0:7];
    integer i;

    // Initialize memory contents and output
    initial begin
        for (i = 0; i < 8; i = i + 1) begin
            mem[i] = 8'h00;
        end
        dout = 8'bz;
    end

    always @(posedge clk) begin
        // Synchronous write
        if (we) begin
            mem[addr] <= din;
        end

        // Synchronous read with tri-state output when read is disabled
        if (re) begin
            dout <= mem[addr];
        end else begin
            dout <= 8'bz;
        end
    end

endmodule