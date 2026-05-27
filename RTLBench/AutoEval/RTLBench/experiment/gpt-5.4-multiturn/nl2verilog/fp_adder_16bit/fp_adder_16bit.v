// Half-precision (IEEE-754 binary16) floating-point adder
// Module: fp_adder_16bit
// - Inputs : a[15:0], b[15:0]
// - Output : s[15:0]
// Rounding mode: round-to-nearest-even

module fp_adder_16bit (
    input  [15:0] a,
    input  [15:0] b,
    output reg [15:0] s
);

    // ------------------------------------------------------------------------
    // Right shift with sticky-bit generation for 14-bit significand:
    // format = [hidden_or_integer_bit : fraction(10) : guard : round : sticky]
    // ------------------------------------------------------------------------
    function [13:0] shift_right_sticky14;
        input [13:0] val;
        input [4:0]  shamt;
        reg   [13:0] tmp;
        reg          sticky;
        integer      k;
        begin
            if (shamt == 0) begin
                shift_right_sticky14 = val;
            end else if (shamt >= 14) begin
                sticky = |val;
                shift_right_sticky14 = 14'b0;
                shift_right_sticky14[0] = sticky;
            end else begin
                tmp = val >> shamt;
                sticky = 1'b0;
                for (k = 0; k < 14; k = k + 1) begin
                    if (k < shamt)
                        sticky = sticky | val[k];
                end
                tmp[0] = tmp[0] | sticky;
                shift_right_sticky14 = tmp;
            end
        end
    endfunction

    // ------------------------------------------------------------------------
    // Internal signals
    // ------------------------------------------------------------------------
    reg        sign_a, sign_b;
    reg [4:0]  exp_a, exp_b;
    reg [9:0]  frac_a, frac_b;

    reg        a_is_zero, b_is_zero;
    reg        a_is_inf,  b_is_inf;
    reg        a_is_nan,  b_is_nan;

    reg [10:0] mant_a, mant_b;          // 1.hidden + 10 fraction bits, or 0.frac for subnormal
    reg [13:0] mant_ext_a, mant_ext_b;  // mantissa with GRS bits appended
    reg [4:0]  exp_eff_a, exp_eff_b;    // effective exponent; subnormals use 1

    reg        sign_large, sign_small;
    reg [4:0]  exp_large, exp_small;
    reg [13:0] mant_large, mant_small;
    reg [4:0]  exp_diff;
    reg [13:0] mant_small_shifted;

    reg        sign_res;
    reg [4:0]  exp_res_eff;
    reg [13:0] sig_res;                 // normalized/denormalized significand with GRS
    reg [14:0] add_res;
    reg [13:0] sub_res;

    reg [10:0] frac_round_pre;
    reg [10:0] frac_round_post;
    reg        round_inc;
    reg        guard_bit, round_bit, sticky_bit, lsb_bit;

    integer    i;
    integer    lead_pos;
    integer    shift_left;

    always @* begin
        // --------------------------------------------------------------------
        // Default output
        // --------------------------------------------------------------------
        s = 16'h0000;

        // --------------------------------------------------------------------
        // Unpack fields
        // --------------------------------------------------------------------
        sign_a = a[15];
        exp_a  = a[14:10];
        frac_a = a[9:0];

        sign_b = b[15];
        exp_b  = b[14:10];
        frac_b = b[9:0];

        // --------------------------------------------------------------------
        // Classify inputs
        // --------------------------------------------------------------------
        a_is_zero = (exp_a == 5'd0)  && (frac_a == 10'd0);
        b_is_zero = (exp_b == 5'd0)  && (frac_b == 10'd0);

        a_is_inf  = (exp_a == 5'h1F) && (frac_a == 10'd0);
        b_is_inf  = (exp_b == 5'h1F) && (frac_b == 10'd0);

        a_is_nan  = (exp_a == 5'h1F) && (frac_a != 10'd0);
        b_is_nan  = (exp_b == 5'h1F) && (frac_b != 10'd0);

        // --------------------------------------------------------------------
        // Special case handling
        // --------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Canonical quiet NaN
            s = 16'h7E00;
        end else if (a_is_inf && b_is_inf) begin
            if (sign_a != sign_b) begin
                // inf + (-inf) = NaN
                s = 16'h7E00;
            end else begin
                s = {sign_a, 5'h1F, 10'd0};
            end
        end else if (a_is_inf) begin
            s = {sign_a, 5'h1F, 10'd0};
        end else if (b_is_inf) begin
            s = {sign_b, 5'h1F, 10'd0};
        end else if (a_is_zero && b_is_zero) begin
            // Return +0 for exact zero result
            s = 16'h0000;
        end else if (a_is_zero) begin
            s = b;
        end else if (b_is_zero) begin
            s = a;
        end else begin
            // ----------------------------------------------------------------
            // Build effective mantissas/exponents
            // Normal   : mant = 1.frac, exp_eff = exp
            // Subnormal: mant = 0.frac, exp_eff = 1
            // ----------------------------------------------------------------
            mant_a     = (exp_a == 5'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
            mant_b     = (exp_b == 5'd0) ? {1'b0, frac_b} : {1'b1, frac_b};
            mant_ext_a = {mant_a, 3'b000};
            mant_ext_b = {mant_b, 3'b000};
            exp_eff_a  = (exp_a == 5'd0) ? 5'd1 : exp_a;
            exp_eff_b  = (exp_b == 5'd0) ? 5'd1 : exp_b;

            // ----------------------------------------------------------------
            // Select larger operand by magnitude
            // ----------------------------------------------------------------
            if ((exp_eff_a > exp_eff_b) ||
                ((exp_eff_a == exp_eff_b) && (mant_ext_a >= mant_ext_b))) begin
                sign_large = sign_a;
                sign_small = sign_b;
                exp_large  = exp_eff_a;
                exp_small  = exp_eff_b;
                mant_large = mant_ext_a;
                mant_small = mant_ext_b;
            end else begin
                sign_large = sign_b;
                sign_small = sign_a;
                exp_large  = exp_eff_b;
                exp_small  = exp_eff_a;
                mant_large = mant_ext_b;
                mant_small = mant_ext_a;
            end

            exp_diff           = exp_large - exp_small;
            mant_small_shifted = shift_right_sticky14(mant_small, exp_diff);

            sign_res   = sign_large;
            exp_res_eff = exp_large;
            sig_res    = 14'd0;
            add_res    = 15'd0;
            sub_res    = 14'd0;

            // ----------------------------------------------------------------
            // Add or subtract significands depending on signs
            // ----------------------------------------------------------------
            if (sign_large == sign_small) begin
                // Same sign => addition
                add_res = {1'b0, mant_large} + {1'b0, mant_small_shifted};

                if (add_res[14]) begin
                    // Carry-out: shift right by 1, jam dropped bit into sticky
                    sig_res      = add_res[14:1];
                    sig_res[0]   = sig_res[0] | add_res[0];
                    exp_res_eff  = exp_large + 5'd1;
                end else begin
                    sig_res      = add_res[13:0];
                    exp_res_eff  = exp_large;
                end
            end else begin
                // Different signs => subtraction
                if (mant_large == mant_small_shifted && exp_diff == 0) begin
                    // Exact cancellation
                    s = 16'h0000;
                end else begin
                    sub_res     = mant_large - mant_small_shifted;
                    sig_res     = sub_res;
                    exp_res_eff = exp_large;

                    // Normalize left while result is non-zero and exponent can reduce
                    if (sig_res != 14'd0) begin
                        lead_pos = -1;
                        for (i = 13; i >= 0; i = i - 1) begin
                            if ((lead_pos == -1) && sig_res[i])
                                lead_pos = i;
                        end

                        if (lead_pos != -1) begin
                            shift_left = 13 - lead_pos;
                            for (i = 0; i < shift_left; i = i + 1) begin
                                if ((exp_res_eff > 5'd1) && (sig_res[13] == 1'b0)) begin
                                    sig_res     = sig_res << 1;
                                    exp_res_eff = exp_res_eff - 5'd1;
                                end
                            end
                        end
                    end
                end
            end

            // ----------------------------------------------------------------
            // Final result assembly if not already produced by exact cancellation
            // ----------------------------------------------------------------
            if (s == 16'h0000 && !(a_is_zero && b_is_zero) && !(a_is_zero ^ b_is_zero)) begin
                // If exact cancellation occurred above, keep zero.
                // Otherwise continue only when sig_res is non-zero.
                if (sig_res != 14'd0) begin
                    // --------------------------------------------------------
                    // Round to nearest even using GRS bits
                    // --------------------------------------------------------
                    guard_bit   = sig_res[2];
                    round_bit   = sig_res[1];
                    sticky_bit  = sig_res[0];
                    lsb_bit     = sig_res[3];

                    round_inc = guard_bit && (round_bit || sticky_bit || lsb_bit);

                    frac_round_pre  = sig_res[13:3];
                    frac_round_post = frac_round_pre + {{10{1'b0}}, round_inc};

                    // Handle rounding overflow for normalized results
                    if (sig_res[13] && frac_round_post[10] == 1'b0) begin
                        // Impossible for a valid normalized number; keep as-is
                        frac_round_post = frac_round_pre;
                    end

                    // If normalized significand overflows after rounding:
                    // 1.111... + 1 ulp -> 10.000...
                    if (sig_res[13] && (frac_round_post == 11'b100000000000)) begin
                        frac_round_post = 11'b010000000000;
                        exp_res_eff     = exp_res_eff + 5'd1;
                    end

                    // --------------------------------------------------------
                    // Pack result
                    // --------------------------------------------------------
                    if (exp_res_eff >= 5'h1F) begin
                        // Overflow => infinity
                        s = {sign_res, 5'h1F, 10'd0};
                    end else if (exp_res_eff > 5'd1) begin
                        // Normal result
                        s = {sign_res, exp_res_eff, frac_round_post[9:0]};
                    end else begin
                        // exp_res_eff == 1 : could be normal minimum or subnormal
                        if (frac_round_post[10]) begin
                            // Became minimum normal after rounding
                            s = {sign_res, 5'd1, frac_round_post[9:0]};
                        end else begin
                            // Subnormal
                            s = {sign_res, 5'd0, frac_round_post[9:0]};
                        end
                    end
                end
            end
        end
    end

endmodule