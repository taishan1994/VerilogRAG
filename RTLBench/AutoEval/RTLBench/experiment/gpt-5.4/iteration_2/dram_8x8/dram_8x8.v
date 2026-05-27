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
    integer      i;

    // Initialize memory and output for deterministic simulation behavior.
    initial begin
        dout = 8'h00;
        for (i = 0; i < 8; i = i + 1) begin
            mem[i] = 8'h00;
        end
    end

    // 8x8 synchronous DRAM-style behavior:
    // - Write occurs on the rising edge of clk when we is asserted.
    // - Read occurs on the rising edge of clk when re is asserted.
    // - During simultaneous read and write to the same address, the read
    //   returns the previous memory contents (read-before-write behavior).
    //   This is achieved by scheduling both operations with nonblocking
    //   assignments in the same clocked process.
    always @(posedge clk) begin
        if (re) begin
            dout <= mem[addr];
        end

        if (we) begin
            mem[addr] <= din;
        end
    end

endmodule