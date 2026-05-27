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

    reg    [7:0] dout;
    reg    [7:0] mem [0:7];

    // 8x8-bit synchronous DRAM
    // - Write occurs on rising edge of clk when we is asserted
    // - Read occurs on rising edge of clk when re is asserted
    // - If read and write are asserted together to the same address,
    //   dout returns the newly written data (write-through behavior)

    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= din;
        end

        if (re) begin
            if (we)
                dout <= din;
            else
                dout <= mem[addr];
        end
    end

endmodule