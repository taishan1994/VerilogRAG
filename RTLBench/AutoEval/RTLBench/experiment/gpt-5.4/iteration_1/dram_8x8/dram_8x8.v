module dram_8x8 (
    clk,
    we,
    re,
    addr,
    din,
    dout
);

    input        clk;
    input        we;
    input        re;
    input  [2:0] addr;
    input  [7:0] din;
    output [7:0] dout;

    reg    [7:0] mem [0:7];
    reg    [7:0] dout_reg;
    integer      i;

    // Drive the output only during read enable.
    // When re is deasserted, the output is placed in high impedance.
    assign dout = re ? dout_reg : 8'bz;

    // Initialize memory contents and output register to zero.
    // This matches the expected simulation behavior.
    initial begin
        dout_reg = 8'h00;
        for (i = 0; i < 8; i = i + 1) begin
            mem[i] = 8'h00;
        end
    end

    // 8x8-bit synchronous DRAM behavior:
    // - Write occurs on the rising edge of clk when we is asserted.
    // - Read data is captured on the rising edge of clk when re is asserted.
    // - If read and write are asserted together, dout_reg returns din
    //   on that clock edge (write-through behavior).
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= din;
        end

        if (re) begin
            if (we) begin
                dout_reg <= din;
            end else begin
                dout_reg <= mem[addr];
            end
        end
    end

endmodule