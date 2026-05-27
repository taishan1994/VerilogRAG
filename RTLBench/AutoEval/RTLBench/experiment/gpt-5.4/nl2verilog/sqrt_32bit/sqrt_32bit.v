module sqrt_32bit (
    input      [31:0] d,
    output reg [15:0] s
);

    // Internal working variables for combinational integer square root
    reg [31:0] rem;
    reg [31:0] res;
    reg [31:0] bit;
    integer i;

    // Combinational non-restoring / digit-by-digit square root
    // Computes floor(sqrt(d)) for an unsigned 32-bit input.
    always @(*) begin
        rem = d;
        res = 32'd0;
        bit = 32'h4000_0000; // Highest power-of-4 <= 32 bits

        // Fixed 16 iterations for a 32-bit input -> 16-bit root
        for (i = 0; i < 16; i = i + 1) begin
            if (rem >= (res + bit)) begin
                rem = rem - (res + bit);
                res = (res >> 1) + bit;
            end
            else begin
                res = (res >> 1);
            end
            bit = bit >> 2;
        end

        s = res[15:0];
    end

endmodule