module fp_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] p
);

    // Field extraction
    reg        sign_a, sign_b, sign_p;
    reg [7:0]  exp_a, exp_b;
    reg [22:0] frac_a, frac_b;

    // Special-case flags
    reg a_is_zero, b_is_zero;
    reg a_is_inf,  b_is_inf;
    reg a_is_nan,  b_is_nan;

    // Internal operands
    reg [23:0] mant_a, mant_b;
    reg [47:0] product;
    reg [47:0] norm_product;

    // Normalization / exponent handling
    integer exp_a_unbiased;
    integer exp_b_unbiased;
    integer exp_sum_unbiased;
    integer exp_norm_unbiased;
    integer shift_amt;
    integer sub_shift;

    // Leading-one detection
    integer i;
    reg [5:0] msb_pos;
    reg       found_msb;

    // Significand with GRS bits:
    // [26:3] = 24-bit significand (including hidden bit when normal)
    // [2]    = guard
    // [1]    = round
    // [0]    = sticky
    reg [26:0] sig_grs;
    reg [26:0] sig_shifted;

    // Rounding
    reg [24:0] rounded_sig_ext;
    reg [23:0] rounded_sig;
    reg [23:0] rounded_sub_sig;
    reg        round_up;
    reg        sticky_extra;

    always @* begin
        // Default decode
        sign_a = a[31];
        sign_b = b[31];
        exp_a  = a[30:23];
        exp_b  = b[30:23];
        frac_a = a[22:0];
        frac_b = b[22:0];

        sign_p = sign_a ^ sign_b;

        a_is_zero = (exp_a == 8'd0) && (frac_a == 23'd0);
        b_is_zero = (exp_b == 8'd0) && (frac_b == 23'd0);

        a_is_inf  = (exp_a == 8'hFF) && (frac_a == 23'd0);
        b_is_inf  = (exp_b == 8'hFF) && (frac_b == 23'd0);

        a_is_nan  = (exp_a == 8'hFF) && (frac_a != 23'd0);
        b_is_nan  = (exp_b == 8'hFF) && (frac_b != 23'd0);

        // Default output
        p = 32'd0;

        // ---------------------------------------------------------------------
        // Special cases
        // ---------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Quiet NaN
            p = 32'h7FC00000;
        end
        else if ((a_is_inf && b_is_zero) || (b_is_inf && a_is_zero)) begin
            // Invalid operation: infinity * zero = NaN
            p = 32'h7FC00000;
        end
        else if (a_is_inf || b_is_inf) begin
            // Infinity result
            p = {sign_p, 8'hFF, 23'd0};
        end
        else if (a_is_zero || b_is_zero) begin
            // Signed zero
            p = {sign_p, 8'd0, 23'd0};
        end
        else begin
            // -----------------------------------------------------------------
            // Finite, non-zero multiply
            // -----------------------------------------------------------------

            // Form mantissas
            // Normal:   1.frac
            // Subnormal:0.frac
            mant_a = (exp_a == 8'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
            mant_b = (exp_b == 8'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

            // Unbiased exponents
            // For subnormal numbers, exponent is -126
            exp_a_unbiased = (exp_a == 8'd0) ? -126 : (exp_a - 127);
            exp_b_unbiased = (exp_b == 8'd0) ? -126 : (exp_b - 127);

            exp_sum_unbiased = exp_a_unbiased + exp_b_unbiased;

            // 24x24 mantissa multiply
            product = mant_a * mant_b;

            if (product == 48'd0) begin
                p = {sign_p, 8'd0, 23'd0};
            end
            else begin
                // -------------------------------------------------------------
                // Find MSB position in product
                // -------------------------------------------------------------
                found_msb = 1'b0;
                msb_pos   = 6'd0;
                for (i = 47; i >= 0; i = i - 1) begin
                    if (!found_msb && product[i]) begin
                        found_msb = 1'b1;
                        msb_pos   = i[5:0];
                    end
                end

                // Normalize so leading 1 is aligned to bit 46
                exp_norm_unbiased = exp_sum_unbiased + (msb_pos - 46);

                if (msb_pos == 6'd47) begin
                    // Product in [2.0, 4.0): effectively shift right by 1
                    // Build significand + guard/round/sticky directly
                    sig_grs = {
                        product[47:24],   // 24-bit significand
                        product[23],      // guard
                        product[22],      // round
                        |product[21:0]    // sticky
                    };
                end
                else begin
                    // Product < 2.0, left shift as needed (no precision loss)
                    shift_amt    = 46 - msb_pos;
                    norm_product = product << shift_amt;
                    sig_grs = {
                        norm_product[46:23], // 24-bit significand
                        norm_product[22],    // guard
                        norm_product[21],    // round
                        |norm_product[20:0]  // sticky
                    };
                end

                // -------------------------------------------------------------
                // Handle exponent range
                // -------------------------------------------------------------
                if (exp_norm_unbiased > 127) begin
                    // Overflow -> infinity
                    p = {sign_p, 8'hFF, 23'd0};
                end
                else if (exp_norm_unbiased >= -126) begin
                    // ---------------------------------------------------------
                    // Normal result
                    // ---------------------------------------------------------
                    round_up = sig_grs[2] && (sig_grs[1] || sig_grs[0] || sig_grs[3]);

                    rounded_sig_ext = {1'b0, sig_grs[26:3]} + (round_up ? 25'd1 : 25'd0);

                    if (rounded_sig_ext[24]) begin
                        // Rounding caused carry-out: renormalize
                        rounded_sig       = rounded_sig_ext[24:1];
                        exp_norm_unbiased = exp_norm_unbiased + 1;
                    end
                    else begin
                        rounded_sig = rounded_sig_ext[23:0];
                    end

                    if (exp_norm_unbiased > 127) begin
                        // Rounding overflow
                        p = {sign_p, 8'hFF, 23'd0};
                    end
                    else begin
                        p = {
                            sign_p,
                            (exp_norm_unbiased + 127)[7:0],
                            rounded_sig[22:0]
                        };
                    end
                end
                else begin
                    // ---------------------------------------------------------
                    // Subnormal result or underflow to zero
                    // Shift significand right by the amount needed to force
                    // exponent to -126, then encode with exp=0.
                    // ---------------------------------------------------------
                    sub_shift   = (-126 - exp_norm_unbiased);
                    sig_shifted = sig_grs;

                    if (sub_shift >= 27) begin
                        // Too small: all significant bits shift out
                        // Value is well below half of minimum subnormal
                        sig_shifted = 27'd0;
                    end
                    else if (sub_shift > 0) begin
                        sig_shifted   = sig_grs >> sub_shift;
                        sticky_extra  = 1'b0;
                        for (i = 0; i < 27; i = i + 1) begin
                            if (i < sub_shift)
                                sticky_extra = sticky_extra | sig_grs[i];
                        end
                        sig_shifted[0] = sig_shifted[0] | sticky_extra;
                    end

                    round_up = sig_shifted[2] && (sig_shifted[1] || sig_shifted[0] || sig_shifted[3]);

                    rounded_sub_sig = sig_shifted[26:3] + (round_up ? 24'd1 : 24'd0);

                    if (rounded_sub_sig[23]) begin
                        // Rounded up into the smallest normal number
                        p = {sign_p, 8'd1, 23'd0};
                    end
                    else begin
                        p = {sign_p, 8'd0, rounded_sub_sig[22:0]};
                    end
                end
            end
        end
    end

endmodule