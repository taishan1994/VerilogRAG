module fp_adder_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] s
);

    //--------------------------------------------------------------------------
    // IEEE754 single-precision floating-point adder
    // - Handles: zero, subnormal, normal, infinity, NaN
    // - Rounding mode: round-to-nearest-even
    // - Combinational implementation
    //--------------------------------------------------------------------------

    // Right-shift with sticky-bit generation.
    // Input/output mantissa format: {hidden_bit, frac[22:0], guard, round, sticky}
    function [26:0] shift_right_sticky;
        input [26:0] in_val;
        input [7:0]  shamt;
        reg   [26:0] tmp;
        reg          sticky;
        integer      i;
        begin
            if (shamt == 0) begin
                shift_right_sticky = in_val;
            end else if (shamt >= 27) begin
                shift_right_sticky = 27'd0;
                shift_right_sticky[0] = |in_val;
            end else begin
                tmp    = in_val >> shamt;
                sticky = 1'b0;
                for (i = 0; i < 27; i = i + 1) begin
                    if (i < shamt)
                        sticky = sticky | in_val[i];
                end
                tmp[0] = tmp[0] | sticky;
                shift_right_sticky = tmp;
            end
        end
    endfunction

    reg        sign_a, sign_b;
    reg [7:0]  exp_a, exp_b;
    reg [22:0] frac_a, frac_b;

    reg        a_is_nan, b_is_nan;
    reg        a_is_inf, b_is_inf;
    reg        a_is_zero, b_is_zero;

    reg [7:0]  eff_exp_a, eff_exp_b;
    reg [26:0] mant_a, mant_b;

    reg        sign_large, sign_small;
    reg [7:0]  exp_large, exp_small;
    reg [26:0] mant_large, mant_small;

    reg [7:0]  exp_diff;
    reg [26:0] mant_small_shifted;

    reg        sign_res;
    reg [7:0]  exp_res;
    reg [27:0] mant_add;
    reg [26:0] mant_res;

    reg [23:0] frac_round_in;
    reg [24:0] frac_round_ext;
    reg [23:0] frac_round_out;
    reg        guard_bit, round_bit, sticky_bit;
    reg        round_inc;

    reg [7:0]  exp_field;
    reg [22:0] frac_field;

    integer k;

    always @* begin
        // Default output
        s = 32'd0;

        // Unpack inputs
        sign_a = a[31];
        exp_a  = a[30:23];
        frac_a = a[22:0];

        sign_b = b[31];
        exp_b  = b[30:23];
        frac_b = b[22:0];

        // Classify inputs
        a_is_nan  = (exp_a == 8'hFF) && (frac_a != 23'd0);
        b_is_nan  = (exp_b == 8'hFF) && (frac_b != 23'd0);
        a_is_inf  = (exp_a == 8'hFF) && (frac_a == 23'd0);
        b_is_inf  = (exp_b == 8'hFF) && (frac_b == 23'd0);
        a_is_zero = (exp_a == 8'd0)  && (frac_a == 23'd0);
        b_is_zero = (exp_b == 8'd0)  && (frac_b == 23'd0);

        //--------------------------------------------------------------------------
        // Special-case handling
        //--------------------------------------------------------------------------

        if (a_is_nan || b_is_nan) begin
            // Quiet NaN
            s = 32'h7FC00000;
        end else if (a_is_inf && b_is_inf) begin
            if (sign_a != sign_b) begin
                // +Inf + -Inf = NaN
                s = 32'h7FC00000;
            end else begin
                // Same-signed infinities
                s = {sign_a, 8'hFF, 23'd0};
            end
        end else if (a_is_inf) begin
            s = {sign_a, 8'hFF, 23'd0};
        end else if (b_is_inf) begin
            s = {sign_b, 8'hFF, 23'd0};
        end else if (a_is_zero && b_is_zero) begin
            // Return +0 for exact zero result from signed zeros
            s = 32'd0;
        end else if (a_is_zero) begin
            s = b;
        end else if (b_is_zero) begin
            s = a;
        end else begin
            //--------------------------------------------------------------------------
            // Prepare effective exponents and mantissas
            //--------------------------------------------------------------------------
            eff_exp_a = (exp_a == 8'd0) ? 8'd1 : exp_a;
            eff_exp_b = (exp_b == 8'd0) ? 8'd1 : exp_b;

            mant_a = { (exp_a != 8'd0), frac_a, 3'b000 };
            mant_b = { (exp_b != 8'd0), frac_b, 3'b000 };

            //--------------------------------------------------------------------------
            // Order operands by magnitude: large >= small
            //--------------------------------------------------------------------------
            if ((eff_exp_a > eff_exp_b) ||
                ((eff_exp_a == eff_exp_b) && (mant_a >= mant_b))) begin
                sign_large = sign_a;
                sign_small = sign_b;
                exp_large  = eff_exp_a;
                exp_small  = eff_exp_b;
                mant_large = mant_a;
                mant_small = mant_b;
            end else begin
                sign_large = sign_b;
                sign_small = sign_a;
                exp_large  = eff_exp_b;
                exp_small  = eff_exp_a;
                mant_large = mant_b;
                mant_small = mant_a;
            end

            // Align smaller operand
            exp_diff           = exp_large - exp_small;
            mant_small_shifted = shift_right_sticky(mant_small, exp_diff);

            //--------------------------------------------------------------------------
            // Add/Subtract significands
            //--------------------------------------------------------------------------
            sign_res = sign_large;
            exp_res  = exp_large;
            mant_res = 27'd0;
            mant_add = 28'd0;

            if (sign_large == sign_small) begin
                // Same sign => addition
                mant_add = {1'b0, mant_large} + {1'b0, mant_small_shifted};

                if (mant_add[27]) begin
                    // Normalize right by 1 with sticky preservation
                    mant_res    = mant_add[27:1];
                    mant_res[0] = mant_add[1] | mant_add[0];
                    exp_res     = exp_large + 8'd1;
                end else begin
                    mant_res = mant_add[26:0];
                    exp_res  = exp_large;
                end
            end else begin
                // Different signs => subtraction
                if (mant_large >= mant_small_shifted) begin
                    mant_res = mant_large - mant_small_shifted;
                    sign_res = sign_large;
                    exp_res  = exp_large;
                end else begin
                    mant_res = mant_small_shifted - mant_large;
                    sign_res = sign_small;
                    exp_res  = exp_large;
                end

                // Exact cancellation
                if (mant_res == 27'd0) begin
                    s = 32'd0;
                end else begin
                    // Normalize left while exponent can still decrease
                    for (k = 0; k < 26; k = k + 1) begin
                        if ((mant_res[26] == 1'b0) && (exp_res > 8'd1))
                        begin
                            mant_res = mant_res << 1;
                            exp_res  = exp_res - 8'd1;
                        end
                    end

                    //--------------------------------------------------------------------------
                    // Round and pack
                    //--------------------------------------------------------------------------

                    guard_bit     = mant_res[2];
                    round_bit     = mant_res[1];
                    sticky_bit    = mant_res[0];
                    frac_round_in = mant_res[26:3];

                    // Round to nearest even
                    round_inc = guard_bit & (round_bit | sticky_bit | frac_round_in[0]);
                    frac_round_ext = {1'b0, frac_round_in} + {24'd0, round_inc};
                    frac_round_out = frac_round_ext[23:0];

                    // Determine whether result is normal or subnormal before final pack
                    if (exp_res > 8'd1) begin
                        exp_field = exp_res;

                        // Rounding overflow in significand
                        if (frac_round_ext[24]) begin
                            frac_round_out = frac_round_ext[24:1];
                            if (exp_field == 8'hFE) begin
                                s = {sign_res, 8'hFF, 23'd0};
                            end else begin
                                exp_field = exp_field + 8'd1;
                                frac_field = frac_round_out[22:0];
                                s = {sign_res, exp_field, frac_field};
                            end
                        end else begin
                            frac_field = frac_round_out[22:0];
                            s = {sign_res, exp_field, frac_field};
                        end
                    end else begin
                        // exp_res == 1 : may be either smallest normal or subnormal
                        if (mant_res[26]) begin
                            // Smallest normal range
                            exp_field = 8'd1;

                            if (frac_round_ext[24]) begin
                                frac_round_out = frac_round_ext[24:1];
                                exp_field = 8'd2;
                            end

                            frac_field = frac_round_out[22:0];
                            s = {sign_res, exp_field, frac_field};
                        end else begin
                            // Subnormal range
                            exp_field = 8'd0;

                            // If rounding creates a hidden 1, it becomes the smallest normal
                            if (frac_round_out[23]) begin
                                s = {sign_res, 8'd1, 23'd0};
                            end else begin
                                frac_field = frac_round_out[22:0];
                                if (frac_field == 23'd0)
                                    s = 32'd0;
                                else
                                    s = {sign_res, exp_field, frac_field};
                            end
                        end
                    end
                end
            end

            //--------------------------------------------------------------------------
            // Pack result for same-sign addition path
            //--------------------------------------------------------------------------
            if (sign_large == sign_small) begin
                if (exp_res >= 8'hFF) begin
                    // Overflow => infinity
                    s = {sign_res, 8'hFF, 23'd0};
                end else if (mant_res == 27'd0) begin
                    s = 32'd0;
                end else begin
                    // For addition of subnormals, left-normalize if possible
                    for (k = 0; k < 26; k = k + 1) begin
                        if ((mant_res[26] == 1'b0) && (exp_res > 8'd1))
                        begin
                            mant_res = mant_res << 1;
                            exp_res  = exp_res - 8'd1;
                        end
                    end

                    guard_bit     = mant_res[2];
                    round_bit     = mant_res[1];
                    sticky_bit    = mant_res[0];
                    frac_round_in = mant_res[26:3];

                    // Round to nearest even
                    round_inc = guard_bit & (round_bit | sticky_bit | frac_round_in[0]);
                    frac_round_ext = {1'b0, frac_round_in} + {24'd0, round_inc};
                    frac_round_out = frac_round_ext[23:0];

                    if (exp_res > 8'd1) begin
                        exp_field = exp_res;

                        if (frac_round_ext[24]) begin
                            frac_round_out = frac_round_ext[24:1];
                            if (exp_field == 8'hFE) begin
                                s = {sign_res, 8'hFF, 23'd0};
                            end else begin
                                exp_field = exp_field + 8'd1;
                                frac_field = frac_round_out[22:0];
                                s = {sign_res, exp_field, frac_field};
                            end
                        end else begin
                            frac_field = frac_round_out[22:0];
                            s = {sign_res, exp_field, frac_field};
                        end
                    end else begin
                        if (mant_res[26]) begin
                            exp_field = 8'd1;

                            if (frac_round_ext[24]) begin
                                frac_round_out = frac_round_ext[24:1];
                                exp_field = 8'd2;
                            end

                            frac_field = frac_round_out[22:0];
                            s = {sign_res, exp_field, frac_field};
                        end else begin
                            exp_field = 8'd0;

                            if (frac_round_out[23]) begin
                                s = {sign_res, 8'd1, 23'd0};
                            end else begin
                                frac_field = frac_round_out[22:0];
                                if (frac_field == 23'd0)
                                    s = 32'd0;
                                else
                                    s = {sign_res, exp_field, frac_field};
                            end
                        end
                    end
                end
            end
        end
    end

endmodule