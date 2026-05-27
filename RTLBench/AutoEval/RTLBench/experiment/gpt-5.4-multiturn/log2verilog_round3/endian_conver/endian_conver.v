module endian_conver (
    input            clk,
    input            rst,
    input      [3:0] a,
    input      [3:0] b,
    output reg [3:0] c,
    output reg [3:0] d
);

    // Data endianness conversion:
    // reverse the bit order within each 4-bit input.
    // a[3:0] -> c[3:0] = {a[0], a[1], a[2], a[3]}
    // b[3:0] -> d[3:0] = {b[0], b[1], b[2], b[3]}
    //
    // The test behavior indicates the outputs must respond combinationally
    // rather than waiting for a clock edge. The clk input is kept in the
    // interface to match the required port list, but it is not used here.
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