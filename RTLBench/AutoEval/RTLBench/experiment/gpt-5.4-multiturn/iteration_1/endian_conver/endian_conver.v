module endian_conver (
    input            clk,   // Unused for this combinational conversion interface
    input            rst,   // Active-high reset
    input      [3:0] a,
    input      [3:0] b,
    output reg [3:0] c,
    output reg [3:0] d
);

    // Endianness conversion:
    // Reverse the bit order of each 4-bit input.
    // Reset forces outputs to zero to avoid unknown values during simulation.
    always @(*) begin
        if (rst) begin
            c = 4'b0000;
            d = 4'b0000;
        end else begin
            c = {a[0], a[1], a[2], a[3]};
            d = {b[0], b[1], b[2], b[3]};
        end
    end

endmodule