module fp_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output [31:0] p
);

    // Output register
    reg [31:0] p_reg;
    assign p = p_reg;

    // Field extraction
    reg        sign_a, sign_b, sign_p;
    reg [7:0]  exp_a, exp_b;
    reg [22:0] frac_a, frac_b;

    // Internal significands
    reg [23:0] sig_a, sig_b;
    reg [47:0] product;
    reg [47:0] product_shifted;

    // Result fields
    reg [7:0]  exp_out;
    reg [22:0] frac_out;

    // Temporary variables
    integer exp_unbias_a;
    integer exp_unbias_b;
    integer exp_unbias_p;
    integer shift_count;
    integer sub_shift;
    integer i;

    reg guard_bit;
    reg round_bit;
    reg sticky_bit;
    reg [23:0] mant_round;
    reg [22:0] frac_tmp;

    // Special-case flags
    reg a_is_zero, b_is_zero;
    reg a_is_inf,  b_is_inf;
    reg a_is_nan,  b_is_nan;

    always @(*) begin
        // Default decode
        sign_a = a[31];
        sign_b = b[31];
        exp_a  = a[30:23];
        exp_b  = b[30:23];
        frac_a = a[22:0];
        frac_b = b[22:0];

        sign_p = sign_a ^ sign_b;
        exp_out  = 8'd0;
        frac_out = 23'd0;

        sig_a = 24'd0;
        sig_b = 24'd0;
        product = 48'd0;
        product_shifted = 48'd0;

        exp_unbias_a = 0;
        exp_unbias_b = 0;
        exp_unbias_p = 0;
        shift_count  = 0;
        sub_shift    = 0;

        guard_bit  = 1'b0;
        round_bit  = 1'b0;
        sticky_bit = 1'b0;
        mant_round = 24'd0;
        frac_tmp   = 23'd0;

        // IEEE-754 classification
        a_is_zero = (exp_a == 8'd0)   && (frac_a == 23'd0);
        b_is_zero = (exp_b == 8'd0)   && (frac_b == 23'd0);
        a_is_inf  = (exp_a == 8'hFF)  && (frac_a == 23'd0);
        b_is_inf  = (exp_b == 8'hFF)  && (frac_b == 23'd0);
        a_is_nan  = (exp_a == 8'hFF)  && (frac_a != 23'd0);
        b_is_nan  = (exp_b == 8'hFF)  && (frac_b != 23'd0);

        // Special-case handling
        if (a_is_nan || b_is_nan) begin
            // Quiet NaN
            p_reg = 32'h7FC00000;
        end
        else if ((a_is_inf && b_is_zero) || (b_is_inf && a_is_zero)) begin
            // Invalid operation: infinity * zero = NaN
            p_reg = 32'h7FC00000;
        end
        else if (a_is_inf || b_is_inf) begin
            // Infinity result
            p_reg = {sign_p, 8'hFF, 23'd0};
        end
        else if (a_is_zero || b_is_zero) begin
            // Zero result
            p_reg = {sign_p, 8'd0, 23'd0};
        end
        else begin
            // Build significands and unbiased exponents
            if (exp_a == 8'd0) begin
                // Subnormal
                sig_a = {1'b0, frac_a};
                exp_unbias_a = -126;
            end
            else begin
                // Normal
                sig_a = {1'b1, frac_a};
                exp_unbias_a = exp_a - 127;
            end

            if (exp_b == 8'd0) begin
                // Subnormal
                sig_b = {1'b0, frac_b};
                exp_unbias_b = -126;
            end
            else begin
                // Normal
                sig_b = {1'b1, frac_b};
                exp_unbias_b = exp_b - 127;
            end

            // Multiply 24-bit significands -> 48-bit product
            product = sig_a * sig_b;
            exp_unbias_p = exp_unbias_a + exp_unbias_b;

            // Full normalization: move leading 1 to bit 46/47 region
            if (product[47]) begin
                product = product >> 1;
                exp_unbias_p = exp_unbias_p + 1;
            end
            else begin
                shift_count = 0;
                for (i = 0; i < 47; i = i + 1) begin
                    if ((product[46] == 1'b0) && (product != 48'd0) && (shift_count == i)) begin
                        product = product << 1;
                        exp_unbias_p = exp_unbias_p - 1;
                        shift_count = shift_count + 1;
                    end
                end
            end

            // Overflow -> infinity
            if (exp_unbias_p > 127) begin
                exp_out  = 8'hFF;
                frac_out = 23'd0;
                p_reg = {sign_p, exp_out, frac_out};
            end
            else begin
                // Normal result
                if (exp_unbias_p >= -126) begin
                    // Rounding bits for normalized number
                    guard_bit  = product[22];
                    round_bit  = product[21];
                    sticky_bit = |product[20:0];

                    frac_tmp   = product[45:23];
                    mant_round = {1'b0, frac_tmp};

                    // Round to nearest even
                    if (guard_bit && (round_bit || sticky_bit || frac_tmp[0])) begin
                        mant_round = mant_round + 1'b1;
                    end

                    // Handle rounding overflow in mantissa
                    if (mant_round[23]) begin
                        exp_unbias_p = exp_unbias_p + 1;
                        frac_out = mant_round[23:1];
                    end
                    else begin
                        frac_out = mant_round[22:0];
                    end

                    // Re-check overflow after rounding
                    if (exp_unbias_p > 127) begin
                        exp_out  = 8'hFF;
                        frac_out = 23'd0;
                    end
                    else begin
                        exp_out = exp_unbias_p + 127;
                    end

                    p_reg = {sign_p, exp_out, frac_out};
                end
                else begin
                    // Subnormal or underflow-to-zero
                    sub_shift = -126 - exp_unbias_p;

                    if (sub_shift >= 48) begin
                        // Too small -> zero
                        exp_out  = 8'd0;
                        frac_out = 23'd0;
                        p_reg = {sign_p, exp_out, frac_out};
                    end
                    else begin
                        product_shifted = product >> sub_shift;

                        guard_bit  = product_shifted[22];
                        round_bit  = product_shifted[21];
                        sticky_bit = |product_shifted[20:0];

                        frac_tmp   = product_shifted[45:23];
                        mant_round = {1'b0, frac_tmp};

                        // Round to nearest even
                        if (guard_bit && (round_bit || sticky_bit || frac_tmp[0])) begin
                            mant_round = mant_round + 1'b1;
                        end

                        // A rounded subnormal can become the smallest normal
                        if (mant_round[23]) begin
                            exp_out  = 8'd1;
                            frac_out = 23'd0;
                        end
                        else begin
                            exp_out  = 8'd0;
                            frac_out = mant_round[22:0];
                        end

                        p_reg = {sign_p, exp_out, frac_out};
                    end
                end
            end
        end
    end

endmodule