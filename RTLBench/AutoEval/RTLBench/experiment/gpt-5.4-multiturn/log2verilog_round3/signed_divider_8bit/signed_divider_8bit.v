module signed_divider_8bit (
    input  [7:0] a,   // 8-bit signed dividend
    input  [7:0] b,   // 8-bit signed divisor
    output reg [7:0] q, // 8-bit signed quotient
    output reg [7:0] r  // 8-bit signed remainder
);

    // Signed views of the 8-bit inputs
    wire signed [7:0] a_s = a;
    wire signed [7:0] b_s = b;

    // Internal signed results
    reg signed [7:0] q_s;
    reg signed [7:0] r_s;

    always @* begin
        // Default assignments
        q_s = 8'sd0;
        r_s = 8'sd0;

        if (b_s == 8'sd0) begin
            // Required behavior for divide-by-zero:
            // return 8'hFF on both outputs.
            q_s = -8'sd1;
            r_s = -8'sd1;
        end else begin
            q_s = a_s / b_s;
            r_s = a_s % b_s;
        end

        // Drive packed 8-bit outputs
        q = q_s[7:0];
        r = r_s[7:0];
    end

endmodule