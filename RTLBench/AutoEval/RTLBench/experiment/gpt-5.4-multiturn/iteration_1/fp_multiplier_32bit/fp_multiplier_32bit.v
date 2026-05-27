module fp_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] p
);

    // -------------------------------------------------------------------------
    // Field extraction
    // -------------------------------------------------------------------------
    reg        sign_a, sign_b, sign_p;
    reg [7:0]  exp_a, exp_b;
    reg [22:0] frac_a, frac_b;

    // -------------------------------------------------------------------------
    // Special-case flags
    // -------------------------------------------------------------------------
    reg a_is_zero, b_is_zero;
    reg a_is_inf,  b_is_inf;
    reg a_is_nan,  b_is_nan;

    // -------------------------------------------------------------------------
    // Internal operands
    // -------------------------------------------------------------------------
    reg [23:0] mant_a, mant_b;
    reg [47:0] product;
    reg [47:0] norm_product;

    // -------------------------------------------------------------------------
    // Exponent handling
    // -------------------------------------------------------------------------
    integer exp_a_unbiased;
    integer exp_b_unbiased;
    integer exp_sum_unbiased;
    integer exp_norm_unbiased;
    integer shift_amt;
    integer sub_shift;
    reg [7:0] exp_biased;

    // -------------------------------------------------------------------------
    // Leading-one detection
    // -------------------------------------------------------------------------
    integer i;
    reg [5:0] msb_pos;
    reg       found_msb;

    // -------------------------------------------------------------------------
    // Significand with guard/round/sticky bits
    // [26:3] = 24-bit significand
    // [2]    = guard
    // [1]    = round
    // [0]    = sticky
    // -------------------------------------------------------------------------
    reg [26:0] sig_grs;
    reg [26:0] sig_shifted;

    // -------------------------------------------------------------------------
    // Rounding
    // -------------------------------------------------------------------------
    reg [24:0] rounded_sig_ext;
    reg [23:0] rounded_sig;
    reg [23:0] rounded_sub_sig;
    reg        round_up;
    reg        sticky_extra;

    always @* begin
        // ---------------------------------------------------------------------
        // Default decode
        // ---------------------------------------------------------------------
        sign_a = a[31];
        sign_b = b[31];
        exp_a  = a[30:23];
        exp_b  = b[30:23];
        frac_a = a[22:0];
        frac_b = b[22:0];

        sign_p = sign_a ^ sign_b;

        a_is_zero = (exp_a == 8'd0)  && (frac_a == 23'd0);
        b_is_zero = (exp_b == 8'd0)  && (frac_b == 23'd0);
        a_is_inf  = (exp_a == 8'hFF) && (frac_a == 23'd0);
        b_is_inf  = (exp_b == 8'hFF) && (frac_b == 23'd0);
        a_is_nan  = (exp_a == 8'hFF) && (frac_a != 23'd0);
        b_is_nan  = (exp_b == 8'hFF) && (frac_b != 23'd0);

        // ---------------------------------------------------------------------
        // Default values for internal signals
        // ---------------------------------------------------------------------
        p                = 32'd0;
        mant_a           = 24'd0;
        mant_b           = 24'd0;
        product          = 48'd0;
        norm_product     = 48'd0;
        exp_a_unbiased   = 0;
        exp_b_unbiased   = 0;
        exp_sum_unbiased = 0;
        exp_norm_unbiased= 0;
        shift_amt        = 0;
        sub_shift        = 0;
        exp_biased       = 8'd0;
        msb_pos          = 6'd0;
        found_msb        = 1'b0;
        sig_grs          = 27'd0;
        sig_shifted      = 27'd0;
        rounded_sig_ext  = 25'd0;
        rounded_sig      = 24'd0;
        rounded_sub_sig  = 24'd0;
        round_up         = 1'b0;
        sticky_extra     = 1'b0;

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

            // Normal numbers use an implicit leading 1.
            // Subnormal numbers use an implicit leading 0.
            mant_a = (exp_a == 8'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
            mant_b = (exp_b == 8'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

            // Unbiased exponents.
            // IEEE-754 subnormal numbers have exponent = -126.
            exp_a_unbiased = (exp_a == 8'd0) ? -126 : (exp_a - 127);
            exp_b_unbiased = (exp_b == 8'd0) ? -126 : (exp_b - 127);
            exp_sum_unbiased = exp_a_unbiased + exp_b_unbiased;

            // 24x24 significand multiply.
            product = mant_a * mant_b;

            if (product == 48'd0) begin
                p = {sign_p, 8'd0, 23'd0};
            end
            else begin
                // -------------------------------------------------------------
                // Find the most-significant 1 in the 48-bit product
                // -------------------------------------------------------------
                found_msb = 1'b0;
                msb_pos   = 6'd0;
                for (i = 47; i >= 0; i = i - 1) begin
                    if ((!found_msb) && product[i]) begin
                        found_msb = 1'b1;
                        msb_pos   = i[5:0];
                    end
                end

                // Normalize so that the leading 1 lands at bit 46.
                exp_norm_unbiased = exp_sum_unbiased + (msb_pos - 46);

                if (msb_pos == 6'd47) begin
                    // Product is in [2.0, 4.0)
                    sig_grs = {
                        product[47:24],   // 24-bit significand
                        product[23],      // guard
                        product[22],      // round
                        |product[21:0]    // sticky
                    };
                end
                else begin
                    // Product is below 2.0, so left shift until leading 1 is at bit 46.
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
                // Exponent range handling
                // -------------------------------------------------------------
                if (exp_norm_unbiased > 127) begin
                    // Overflow -> infinity
                    p = {sign_p, 8'hFF, 23'd0};
                end
                else if (exp_norm_unbiased >= -126) begin
                    // ---------------------------------------------------------
                    // Normal result
                    // Round to nearest, ties to even
                    // ---------------------------------------------------------
                    round_up = sig_grs[2] && (sig_grs[1] || sig_grs[0] || sig_grs[3]);

                    rounded_sig_ext = {1'b0, sig_grs[26:3]} +
                                      (round_up ? 25'd1 : 25'd0);

                    if (rounded_sig_ext[24]) begin
                        // Rounding generated a carry, renormalize
                        rounded_sig       = rounded_sig_ext[24:1];
                        exp_norm_unbiased = exp_norm_unbiased + 1;
                    end
                    else begin
                        rounded_sig = rounded_sig_ext[23:0];
                    end

                    if (exp_norm_unbiased > 127) begin
                        // Overflow after rounding
                        p = {sign_p, 8'hFF, 23'd0};
                    end
                    else begin
                        exp_biased = exp_norm_unbiased + 127;
                        p = {sign_p, exp_biased, rounded_sig[22:0]};
                    end
                end
                else begin
                    // ---------------------------------------------------------
                    // Subnormal result or underflow to zero
                    // Shift right so the encoded exponent becomes 0.
                    // ---------------------------------------------------------
                    sub_shift   = -126 - exp_norm_unbiased;
                    sig_shifted = sig_grs;

                    if (sub_shift >= 27) begin
                        // Everything shifts out
                        sig_shifted = 27'd0;
                    end
                    else if (sub_shift > 0) begin
                        sig_shifted  = sig_grs >> sub_shift;
                        sticky_extra = 1'b0;

                        for (i = 0; i < 27; i = i + 1) begin
                            if (i < sub_shift)
                                sticky_extra = sticky_extra | sig_grs[i];
                        end

                        sig_shifted[0] = sig_shifted[0] | sticky_extra;
                    end

                    // Round subnormal result
                    round_up = sig_shifted[2] &&
                               (sig_shifted[1] || sig_shifted[0] || sig_shifted[3]);

                    rounded_sub_sig = sig_shifted[26:3] +
                                      (round_up ? 24'd1 : 24'd0);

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