module sram_8x8 (
    input            clk,
    input            we,
    input            re,
    input      [2:0] addr,
    input      [7:0] din,
    output reg [7:0] dout
);

    // 8-word x 8-bit synchronous SRAM storage
    reg [7:0] mem [0:7];

    integer i;
    initial begin
        // Initialize memory and output to known values
        for (i = 0; i < 8; i = i + 1) begin
            mem[i] = 8'h00;
        end
        dout = 8'h00;
    end

    always @(posedge clk) begin
        // Synchronous write
        if (we) begin
            mem[addr] <= din;
        end

        // Synchronous read
        // When read is disabled, drive output to zero.
        // During simultaneous read/write to the same address,
        // return the newly written data.
        if (re) begin
            if (we) begin
                dout <= din;
            end else begin
                dout <= mem[addr];
            end
        end else begin
            dout <= 8'h00;
        end
    end

endmodule