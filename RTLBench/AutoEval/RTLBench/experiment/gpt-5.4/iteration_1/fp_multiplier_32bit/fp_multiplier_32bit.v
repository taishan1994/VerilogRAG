module fp_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] p
);

    // Input field breakdown
    reg        a_sign, b_sign;
    reg [7:0]  a_exp, b_exp;
    reg [22:0] a_frac, b_frac;

    // Operand classification
    reg a_is_zero, b_is_zero;
    reg a_is_sub,  b_is_sub;
    reg a_is_inf,  b_is_inf;
    reg a_is_nan,  b_is_nan;

    // Internal multiplication path
    reg        result_sign;
    reg [23:0] mant_a, mant_b;
    reg signed [10:0] exp_a_unb, exp_b_unb;
    reg signed [10:0] exp_norm;

    reg [47:0] product_raw;
    reg [47:0] product_norm;

    // Rounding and packing
    reg [24:0] sig25;
    reg [23:0] sig24;
    reg        guard_bit, round_bit, sticky_bit;

    // Subnormal handling
    integer shift_amt;
    reg [24:0] shifted_sub;
    reg [24:0] lost_mask;
    reg [24:0] lost_bits;
    reg [24:0] half_val;

    integer i;

    always @(*) begin
        // ------------------------------------------------------------
        // Defaults
        // ------------------------------------------------------------
        p          = 32'h00000000;
        a_sign     = a[31];
        b_sign     = b[31];
        a_exp      = a[30:23];
        b_exp      = b[30:23];
        a_frac     = a[22:0];
        b_frac     = b[22:0];

        a_is_zero  = (a_exp == 8'h00) && (a_frac == 23'd0);
        b_is_zero  = (b_exp == 8'h00) && (b_frac == 23'd0);
        a_is_sub   = (a_exp == 8'h00) && (a_frac != 23'd0);
        b_is_sub   = (b_exp == 8'h00) && (b_frac != 23'd0);
        a_is_inf   = (a_exp == 8'hFF) && (a_frac == 23'd0);
        b_is_inf   = (b_exp == 8'hFF) && (b_frac == 23'd0);
        a_is_nan   = (a_exp == 8'hFF) && (a_frac != 23'd0);
        b_is_nan   = (b_exp == 8'hFF) && (b_frac != 23'd0);

        result_sign = a_sign ^ b_sign;

        mant_a      = 24'd0;
        mant_b      = 24'd0;
        exp_a_unb   = 11'sd0;
        exp_b_unb   = 11'sd0;
        exp_norm    = 11'sd0;
        product_raw = 48'd0;
        product_norm= 48'd0;
        sig25       = 25'd0;
        sig24       = 24'd0;
        guard_bit   = 1'b0;
        round_bit   = 1'b0;
        sticky_bit  = 1'b0;
        shift_amt   = 0;
        shifted_sub = 25'd0;
        lost_mask   = 25'd0;
        lost_bits   = 25'd0;
        half_val    = 25'd0;

        // ------------------------------------------------------------
        // Special-case handling
        // ------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Quiet NaN
            p = 32'h7FC00000;
        end
        else if ((a_is_inf && b_is_zero) || (b_is_inf && a_is_zero)) begin
            // Invalid: infinity * zero = NaN
            p = 32'h7FC00000;
        end
        else if (a_is_inf || b_is_inf) begin
            // Infinity result
            p[31]    = result_sign;
            p[30:23] = 8'hFF;
            p[22:0]  = 23'd0;
        end
        else if (a_is_zero || b_is_zero) begin
            // Zero result
            p[31]    = result_sign;
            p[30:23] = 8'h00;
            p[22:0]  = 23'd0;
        end
        else begin
            // --------------------------------------------------------
            // Decode operands into sign / unbiased exponent / mantissa
            // --------------------------------------------------------
            if (a_is_sub) begin
                mant_a    = {1'b0, a_frac};
                exp_a_unb = -11'sd126;
            end
            else begin
                mant_a    = {1'b1, a_frac};
                exp_a_unb = $signed({3'b000, a_exp}) - 11'sd127;
            end

            if (b_is_sub) begin
                mant_b    = {1'b0, b_frac};
                exp_b_unb = -11'sd126;
            end
            else begin
                mant_b    = {1'b1, b_frac};
                exp_b_unb = $signed({3'b000, b_exp}) - 11'sd127;
            end

            // --------------------------------------------------------
            // Multiply mantissas and add exponents
            // mant_a/mant_b are 24-bit fixed-point values with binary
            // point between bit[23] and bit[22].
            // --------------------------------------------------------
            product_raw = mant_a * mant_b;
            exp_norm    = exp_a_unb + exp_b_unb;
            product_norm= product_raw;

            // --------------------------------------------------------
            // Normalize so that leading 1 is at bit[46]
            // product in [1.0, 4.0) for normal operands, but may be
            // smaller when subnormals are involved.
            // --------------------------------------------------------
            if (product_norm[47]) begin
                product_norm = product_norm >> 1;
                exp_norm     = exp_norm + 11'sd1;
            end
            else begin
                for (i = 0; i < 47; i = i + 1) begin
                    if ((product_norm != 48'd0) && !product_norm[46]) begin
                        product_norm = product_norm << 1;
                        exp_norm     = exp_norm - 11'sd1;
                    end
                end
            end

            // --------------------------------------------------------
            // Round to nearest-even using guard/round/sticky bits
            // Normalized format:
            //   hidden bit = product_norm[46]
            //   fraction   = product_norm[45:23]
            // --------------------------------------------------------
            sig25      = {1'b0, product_norm[46:23]};
            guard_bit  = product_norm[22];
            round_bit  = product_norm[21];
            sticky_bit = |product_norm[20:0];

            if (guard_bit && (round_bit || sticky_bit || sig25[0])) begin
                sig25 = sig25 + 25'd1;
            end

            // Rounding may create a carry that requires re-normalization
            if (sig25[24]) begin
                sig24    = sig25[24:1];
                exp_norm = exp_norm + 11'sd1;
            end
            else begin
                sig24 = sig25[23:0];
            end

            // --------------------------------------------------------
            // Pack result
            // --------------------------------------------------------
            if (exp_norm > 11'sd127) begin
                // Overflow -> infinity
                p[31]    = result_sign;
                p[30:23] = 8'hFF;
                p[22:0]  = 23'd0;
            end
            else if (exp_norm >= -11'sd126) begin
                // Normal result
                p[31]    = result_sign;
                p[30:23] = exp_norm[7:0] + 8'd127;
                p[22:0]  = sig24[22:0];
            end
            else begin
                // ----------------------------------------------------
                // Subnormal result or underflow to zero
                // shift_amt = number of positions needed to move the
                // hidden bit below the radix point for exponent -126.
                // ----------------------------------------------------
                shift_amt = (-11'sd126 - exp_norm);

                if (shift_amt > 24) begin
                    // Too small -> underflow to zero
                    p[31]    = result_sign;
                    p[30:23] = 8'h00;
                    p[22:0]  = 23'd0;
                end
                else begin
                    sig25 = {1'b0, sig24};
                    shifted_sub = sig25 >> shift_amt;

                    if (shift_amt == 0) begin
                        lost_mask = 25'd0;
                        lost_bits = 25'd0;
                        half_val  = 25'd0;
                    end
                    else begin
                        lost_mask = (25'd1 << shift_amt) - 25'd1;
                        lost_bits = sig25 & lost_mask;
                        half_val  = (25'd1 << (shift_amt - 1));
                    end

                    // Round subnormal result to nearest-even
                    if (shift_amt != 0) begin
                        if ((lost_bits > half_val) ||
                            ((lost_bits == half_val) && shifted_sub[0])) begin
                            shifted_sub = shifted_sub + 25'd1;
                        end
                    end

                    // If subnormal rounding creates a hidden 1 at bit[23],
                    // the result becomes the smallest normal number.
                    if (shifted_sub[23]) begin
                        p[31]    = result_sign;
                        p[30:23] = 8'd1;
                        p[22:0]  = 23'd0;
                    end
                    else begin
                        p[31]    = result_sign;
                        p[30:23] = 8'h00;
                        p[22:0]  = shifted_sub[22:0];
                    end
                end
            end
        end
    end

endmodule