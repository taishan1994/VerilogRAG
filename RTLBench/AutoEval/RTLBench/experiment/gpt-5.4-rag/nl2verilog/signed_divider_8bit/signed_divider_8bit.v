module signed_divider_8bit (
    input  [7:0] a,  // signed dividend
    input  [7:0] b,  // signed divisor
    output reg [7:0] q,  // signed quotient
    output reg [7:0] r   // signed remainder
);

    reg [7:0] abs_a;
    reg [7:0] abs_b;
    reg [7:0] quotient_u;
    reg [7:0] remainder_u;
    reg [8:0] rem_ext;

    reg sign_q;
    reg sign_r;

    integer i;

    always @* begin
        // Default assignments
        abs_a      = 8'h00;
        abs_b      = 8'h00;
        quotient_u = 8'h00;
        remainder_u= 8'h00;
        rem_ext    = 9'h000;
        sign_q     = 1'b0;
        sign_r     = 1'b0;
        q          = 8'h00;
        r          = 8'h00;

        // Divide-by-zero handling
        // Here quotient and remainder are forced to 0
        if (b == 8'h00) begin
            q = 8'h00;
            r = 8'h00;
        end else begin
            // Determine result signs
            sign_q = a[7] ^ b[7];
            sign_r = a[7];

            // Compute absolute values
            abs_a = a[7] ? (~a + 8'h01) : a;
            abs_b = b[7] ? (~b + 8'h01) : b;

            // Unsigned restoring division
            quotient_u = 8'h00;
            rem_ext    = 9'h000;

            for (i = 0; i < 8; i = i + 1) begin
                rem_ext = {rem_ext[7:0], abs_a[7-i]};

                if (rem_ext >= {1'b0, abs_b}) begin
                    rem_ext = rem_ext - {1'b0, abs_b};
                    quotient_u[7-i] = 1'b1;
                end else begin
                    quotient_u[7-i] = 1'b0;
                end
            end

            remainder_u = rem_ext[7:0];

            // Apply quotient sign
            if (sign_q)
                q = ~quotient_u + 8'h01;
            else
                q = quotient_u;

            // Apply remainder sign (same sign as dividend)
            if (sign_r && (remainder_u != 8'h00))
                r = ~remainder_u + 8'h01;
            else
                r = remainder_u;
        end
    end

endmodule