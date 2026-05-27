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

    // Drive the output only during a read operation.
    // When re is deasserted, dout is placed in high impedance.
    assign dout = re ? dout_reg : 8'bz;

    // Initialize storage and registered read data for deterministic simulation.
    initial begin
        dout_reg = 8'h00;
        for (i = 0; i < 8; i = i + 1) begin
            mem[i] = 8'h00;
        end
    end

    // 8x8 synchronous DRAM-style behavior:
    // - Read and write are both synchronous to the rising edge of clk.
    // - If re is asserted, the selected memory location is sampled into dout_reg.
    // - If we is asserted, din is written into the selected memory location.
    // - If re and we are asserted together for the same address, the read returns
    //   the previous contents (read-before-write behavior) because both use
    //   nonblocking assignments in the same clocked process.
    always @(posedge clk) begin
        if (re) begin
            dout_reg <= mem[addr];
        end

        if (we) begin
            mem[addr] <= din;
        end
    end

endmodule