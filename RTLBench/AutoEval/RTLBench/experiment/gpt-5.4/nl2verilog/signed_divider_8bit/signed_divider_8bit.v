module signed_divider_8bit (
    input  [7:0] a,   // signed dividend
    input  [7:0] b,   // signed divisor
    output reg [7:0] q, // signed quotient
    output reg [7:0] r  // signed remainder
);

    reg [7:0] dividend_abs;
    reg [7:0] divisor_abs;
    reg [7:0] quotient_abs;
    reg [7:0] remainder_abs;
    reg [8:0] rem_ext;

    integer i;

    always @(*) begin
        // Default outputs
        q = 8'd0;
        r = 8'd0;

        // Division-by-zero handling
        // Quotient is forced to 0, remainder returns the dividend.
        if (b == 8'd0) begin
            q = 8'd0;
            r = a;
        end else begin
            // Compute absolute values using two's complement arithmetic.
            // This also correctly maps -128 to 8'h80 as an unsigned magnitude.
            if (a[7] == 1'b1)
                dividend_abs = (~a) + 8'd1;
            else
                dividend_abs = a;

            if (b[7] == 1'b1)
                divisor_abs = (~b) + 8'd1;
            else
                divisor_abs = b;

            // Unsigned restoring division
            quotient_abs = dividend_abs;
            rem_ext      = 9'd0;

            for (i = 0; i < 8; i = i + 1) begin
                rem_ext      = {rem_ext[7:0], quotient_abs[7]};
                quotient_abs = {quotient_abs[6:0], 1'b0};

                if (rem_ext >= {1'b0, divisor_abs}) begin
                    rem_ext = rem_ext - {1'b0, divisor_abs};
                    quotient_abs[0] = 1'b1;
                end
            end

            remainder_abs = rem_ext[7:0];

            // Apply signs:
            // quotient sign = sign(a) XOR sign(b)
            // remainder sign = sign(a)
            if (a[7] ^ b[7])
                q = (~quotient_abs) + 8'd1;
            else
                q = quotient_abs;

            if (a[7])
                r = (~remainder_abs) + 8'd1;
            else
                r = remainder_abs;
        end
    end

endmodule