module endian_conver (
    input              clk,
    input              rst,
    input      [3:0]   a,
    input      [3:0]   b,
    output reg [3:0]   c,
    output reg [3:0]   d
);

    // Endianness conversion:
    // Reverse the bit order of each 4-bit input and register the result.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 4'b0000;
            d <= 4'b0000;
        end else begin
            c <= {a[0], a[1], a[2], a[3]};
            d <= {b[0], b[1], b[2], b[3]};
        end
    end

endmodule