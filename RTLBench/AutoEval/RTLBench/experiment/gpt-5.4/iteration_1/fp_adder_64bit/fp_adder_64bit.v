module fp_adder_64bit (
    input  [63:0] a,
    input  [63:0] b,
    output reg [63:0] s
);

    // ------------------------------------------------------------------------
    // Internal declarations
    // ------------------------------------------------------------------------
    reg        sign_a, sign_b;
    reg [10:0] exp_a, exp_b;
    reg [51:0] frac_a, frac_b;

    reg        a_is_zero, b_is_zero;
    reg        a_is_inf,  b_is_inf;
    reg        a_is_nan,  b_is_nan;

    reg [52:0] mant_a, mant_b;          // includes hidden bit for normal numbers
    reg        a_mag_ge_b_mag;

    reg        sign_large, sign_small;
    reg [10:0] exp_large_raw, exp_small_raw;
    reg [10:0] exp_large_eff, exp_small_eff; // denorm exponent treated as 1
    reg [52:0] mant_large, mant_small;

    reg [10:0] exp_diff;
    reg [55:0] ext_large, ext_small;
    reg [55:0] ext_small_shifted;

    reg [56:0] add_result;
    reg [55:0] sub_result;

    reg        sign_res;
    reg [10:0] exp_res;
    reg [55:0] mant_res;

    reg [10:0] exp_out;
    reg [51:0] frac_out;

    reg [52:0] mant_main_norm;
    reg [51:0] mant_main_sub;

    reg        guard_bit, round_bit, sticky_bit;
    reg        round_inc;

    reg [53:0] rounded_norm;
    reg [52:0] rounded_sub;

    reg [5:0]  lzc;
    reg [10:0] shift_left_amt;

    integer i;

    // ------------------------------------------------------------------------
    // Right shift with sticky-bit generation
    // ------------------------------------------------------------------------
    function [55:0] shift_right_sticky56;
        input [55:0] in_val;
        input [10:0] shamt;
        reg sticky;
        integer j;
        begin
            if (shamt == 0) begin
                shift_right_sticky56 = in_val;
            end
            else if (shamt >= 56) begin
                sticky = |in_val;
                shift_right_sticky56 = 56'd0;
                shift_right_sticky56[0] = sticky;
            end
            else begin
                sticky = 1'b0;
                for (j = 0; j < 56; j = j + 1) begin
                    if (j < shamt)
                        sticky = sticky | in_val[j];
                end
                shift_right_sticky56 = in_val >> shamt;
                shift_right_sticky56[0] = shift_right_sticky56[0] | sticky;
            end
        end
    endfunction

    // ------------------------------------------------------------------------
    // Leading-zero count for 56-bit value
    // Returns 56 when input is zero
    // ------------------------------------------------------------------------
    function [5:0] leading_zero_count56;
        input [55:0] in_val;
        integer k;
        reg found;
        begin
            leading_zero_count56 = 6'd56;
            found = 1'b0;
            for (k = 55; k >= 0; k = k - 1) begin
                if (!found && in_val[k]) begin
                    leading_zero_count56 = 6'd55 - k[5:0];
                    found = 1'b1;
                end
            end
        end
    endfunction

    // ------------------------------------------------------------------------
    // Combinational IEEE-754 double-precision floating-point adder
    // Rounding mode: round-to-nearest-even
    // ------------------------------------------------------------------------
    always @* begin
        // Default assignments
        s                = 64'd0;
        sign_a           = a[63];
        sign_b           = b[63];
        exp_a            = a[62:52];
        exp_b            = b[62:52];
        frac_a           = a[51:0];
        frac_b           = b[51:0];

        a_is_zero        = (exp_a == 11'd0) && (frac_a == 52'd0);
        b_is_zero        = (exp_b == 11'd0) && (frac_b == 52'd0);
        a_is_inf         = (exp_a == 11'h7ff) && (frac_a == 52'd0);
        b_is_inf         = (exp_b == 11'h7ff) && (frac_b == 52'd0);
        a_is_nan         = (exp_a == 11'h7ff) && (frac_a != 52'd0);
        b_is_nan         = (exp_b == 11'h7ff) && (frac_b != 52'd0);

        mant_a           = (exp_a == 11'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
        mant_b           = (exp_b == 11'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

        a_mag_ge_b_mag   = 1'b0;

        sign_large       = 1'b0;
        sign_small       = 1'b0;
        exp_large_raw    = 11'd0;
        exp_small_raw    = 11'd0;
        exp_large_eff    = 11'd0;
        exp_small_eff    = 11'd0;
        mant_large       = 53'd0;
        mant_small       = 53'd0;

        exp_diff         = 11'd0;
        ext_large        = 56'd0;
        ext_small        = 56'd0;
        ext_small_shifted= 56'd0;

        add_result       = 57'd0;
        sub_result       = 56'd0;

        sign_res         = 1'b0;
        exp_res          = 11'd0;
        mant_res         = 56'd0;

        exp_out          = 11'd0;
        frac_out         = 52'd0;

        mant_main_norm   = 53'd0;
        mant_main_sub    = 52'd0;

        guard_bit        = 1'b0;
        round_bit        = 1'b0;
        sticky_bit       = 1'b0;
        round_inc        = 1'b0;

        rounded_norm     = 54'd0;
        rounded_sub      = 53'd0;

        lzc              = 6'd0;
        shift_left_amt   = 11'd0;

        // --------------------------------------------------------------------
        // Special-case handling
        // --------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Canonical quiet NaN
            s = 64'h7ff8_0000_0000_0000;
        end
        else if (a_is_inf && b_is_inf) begin
            if (sign_a != sign_b)
                s = 64'h7ff8_0000_0000_0000; // inf - inf = NaN
            else
                s = {sign_a, 11'h7ff, 52'd0};
        end
        else if (a_is_inf) begin
            s = {sign_a, 11'h7ff, 52'd0};
        end
        else if (b_is_inf) begin
            s = {sign_b, 11'h7ff, 52'd0};
        end
        else if (a_is_zero && b_is_zero) begin
            // Return +0 for exact cancellation of signed zeros
            s = 64'd0;
        end
        else if (a_is_zero) begin
            s = b;
        end
        else if (b_is_zero) begin
            s = a;
        end
        else begin
            // ----------------------------------------------------------------
            // Magnitude comparison
            // ----------------------------------------------------------------
            if (exp_a > exp_b)
                a_mag_ge_b_mag = 1'b1;
            else if (exp_a < exp_b)
                a_mag_ge_b_mag = 1'b0;
            else if (mant_a >= mant_b)
                a_mag_ge_b_mag = 1'b1;
            else
                a_mag_ge_b_mag = 1'b0;

            if (a_mag_ge_b_mag) begin
                sign_large    = sign_a;
                sign_small    = sign_b;
                exp_large_raw = exp_a;
                exp_small_raw = exp_b;
                exp_large_eff = (exp_a == 11'd0) ? 11'd1 : exp_a;
                exp_small_eff = (exp_b == 11'd0) ? 11'd1 : exp_b;
                mant_large    = mant_a;
                mant_small    = mant_b;
            end
            else begin
                sign_large    = sign_b;
                sign_small    = sign_a;
                exp_large_raw = exp_b;
                exp_small_raw = exp_a;
                exp_large_eff = (exp_b == 11'd0) ? 11'd1 : exp_b;
                exp_small_eff = (exp_a == 11'd0) ? 11'd1 : exp_a;
                mant_large    = mant_b;
                mant_small    = mant_a;
            end

            // Extend mantissas with GRS bits
            ext_large         = {mant_large, 3'b000};
            ext_small         = {mant_small, 3'b000};

            exp_diff          = exp_large_eff - exp_small_eff;
            ext_small_shifted = shift_right_sticky56(ext_small, exp_diff);

            // ----------------------------------------------------------------
            // Add or subtract depending on sign
            // ----------------------------------------------------------------
            if (sign_large == sign_small) begin
                // Same sign: addition
                add_result = {1'b0, ext_large} + {1'b0, ext_small_shifted};
                sign_res   = sign_large;

                if (add_result[56]) begin
                    // Carry out; normalize right by 1
                    mant_res = add_result[56:1];
                    if (add_result[0])
                        mant_res[0] = 1'b1; // preserve sticky information
                    exp_res  = exp_large_eff + 11'd1;
                end
                else begin
                    mant_res = add_result[55:0];
                    exp_res  = exp_large_eff;
                end
            end
            else begin
                // Different signs: subtraction of smaller magnitude from larger
                sub_result = ext_large - ext_small_shifted;
                sign_res   = sign_large;

                if (sub_result == 56'd0) begin
                    // Exact cancellation
                    s = 64'd0;
                end
                else begin
                    lzc = leading_zero_count56(sub_result);

                    if (exp_large_eff > 11'd1) begin
                        if (lzc < (exp_large_eff - 11'd1))
                            shift_left_amt = lzc;
                        else
                            shift_left_amt = exp_large_eff - 11'd1;
                    end
                    else begin
                        shift_left_amt = 11'd0;
                    end

                    mant_res = sub_result << shift_left_amt;
                    exp_res  = exp_large_eff - shift_left_amt;
                end
            end

            // ----------------------------------------------------------------
            // Pack result if not already forced to zero by cancellation
            // ----------------------------------------------------------------
            if (s == 64'd0 && !((sign_large != sign_small) && (sub_result == 56'd0))) begin
                // Overflow to infinity
                if (exp_res >= 11'h7ff) begin
                    s = {sign_res, 11'h7ff, 52'd0};
                end
                else begin
                    // Normal result: hidden bit present at mant_res[55]
                    if (mant_res[55]) begin
                        exp_out        = exp_res;
                        mant_main_norm = mant_res[55:3];
                        guard_bit      = mant_res[2];
                        round_bit      = mant_res[1];
                        sticky_bit     = mant_res[0];

                        round_inc      = guard_bit &&
                                         (round_bit || sticky_bit || mant_main_norm[0]);

                        rounded_norm   = {1'b0, mant_main_norm} + round_inc;

                        if (rounded_norm[53]) begin
                            // Rounding caused carry-out
                            if (exp_out == 11'h7fe) begin
                                s = {sign_res, 11'h7ff, 52'd0};
                            end
                            else begin
                                exp_out  = exp_out + 11'd1;
                                frac_out = rounded_norm[52:1];
                                s = {sign_res, exp_out, frac_out};
                            end
                        end
                        else begin
                            frac_out = rounded_norm[51:0];
                            s = {sign_res, exp_out, frac_out};
                        end
                    end
                    else begin
                        // Subnormal result
                        exp_out       = 11'd0;
                        mant_main_sub = mant_res[54:3];
                        guard_bit     = mant_res[2];
                        round_bit     = mant_res[1];
                        sticky_bit    = mant_res[0];

                        round_inc     = guard_bit &&
                                        (round_bit || sticky_bit || mant_main_sub[0]);

                        rounded_sub   = {1'b0, mant_main_sub} + round_inc;

                        if (rounded_sub[52]) begin
                            // Rounded subnormal becomes smallest normal
                            s = {sign_res, 11'd1, 52'd0};
                        end
                        else if (rounded_sub[51:0] == 52'd0) begin
                            s = 64'd0;
                        end
                        else begin
                            s = {sign_res, 11'd0, rounded_sub[51:0]};
                        end
                    end
                end
            end
        end
    end

endmodule