module fp_adder_64bit (
    input  [63:0] a,
    input  [63:0] b,
    output reg [63:0] s
);

    //----------------------------------------------------------------------------
    // IEEE-754 Double-Precision Floating-Point Adder
    // - Combinational implementation
    // - Supports:
    //   * Normal numbers
    //   * Subnormal numbers
    //   * Zero
    //   * Infinity
    //   * NaN
    // - Rounding mode: round-to-nearest-even
    //----------------------------------------------------------------------------

    // Shift-right with sticky-bit generation for 56-bit mantissa:
    // format = {hidden_bit, 52-bit fraction, guard, round, sticky}
    function [55:0] shr_sticky_56;
        input [55:0] in_val;
        input [10:0] shamt;
        integer j;
        reg [55:0] tmp;
        reg sticky;
        begin
            tmp    = 56'd0;
            sticky = 1'b0;

            if (shamt == 0) begin
                tmp = in_val;
            end else if (shamt >= 56) begin
                sticky = |in_val;
                tmp    = 56'd0;
                tmp[0] = sticky;
            end else begin
                tmp = in_val >> shamt;
                sticky = 1'b0;
                for (j = 0; j < 56; j = j + 1) begin
                    if ((j < shamt) && in_val[j])
                        sticky = 1'b1;
                end
                tmp[0] = tmp[0] | sticky;
            end

            shr_sticky_56 = tmp;
        end
    endfunction

    //----------------------------------------------------------------------------
    // Internal signals
    //----------------------------------------------------------------------------
    reg        sign_a, sign_b;
    reg [10:0] exp_a, exp_b;
    reg [51:0] frac_a, frac_b;

    reg        a_is_zero, b_is_zero;
    reg        a_is_inf,  b_is_inf;
    reg        a_is_nan,  b_is_nan;
    reg        a_is_den,  b_is_den;

    reg [10:0] eff_exp_a, eff_exp_b;   // effective exponent (subnormal treated as exp=1)
    reg [52:0] sig_a, sig_b;           // {hidden, fraction}
    reg [55:0] mant_a, mant_b;         // {hidden, fraction, G, R, S}

    reg        sign_large, sign_small;
    reg [10:0] exp_large, exp_small;
    reg [55:0] mant_large, mant_small;
    reg [52:0] sig_large_cmp, sig_small_cmp;

    reg [10:0] exp_diff;
    reg [55:0] mant_small_shifted;

    reg [56:0] add_sum;
    reg [55:0] mant_post;
    reg [10:0] exp_post;
    reg        sign_post;

    reg        round_up;
    reg [53:0] rounded_sig_ext;        // one extra bit for rounding overflow
    reg [52:0] sig_final;              // final significand {hidden, fraction}

    integer i;

    //----------------------------------------------------------------------------
    // Main combinational logic
    //----------------------------------------------------------------------------
    always @* begin
        // Default output
        s = 64'd0;

        // Unpack inputs
        sign_a = a[63];
        exp_a  = a[62:52];
        frac_a = a[51:0];

        sign_b = b[63];
        exp_b  = b[62:52];
        frac_b = b[51:0];

        // Classify inputs
        a_is_zero = (exp_a == 11'd0) && (frac_a == 52'd0);
        b_is_zero = (exp_b == 11'd0) && (frac_b == 52'd0);

        a_is_inf  = (exp_a == 11'h7FF) && (frac_a == 52'd0);
        b_is_inf  = (exp_b == 11'h7FF) && (frac_b == 52'd0);

        a_is_nan  = (exp_a == 11'h7FF) && (frac_a != 52'd0);
        b_is_nan  = (exp_b == 11'h7FF) && (frac_b != 52'd0);

        a_is_den  = (exp_a == 11'd0) && (frac_a != 52'd0);
        b_is_den  = (exp_b == 11'd0) && (frac_b != 52'd0);

        // Default internal values
        eff_exp_a = (exp_a == 11'd0) ? 11'd1 : exp_a;
        eff_exp_b = (exp_b == 11'd0) ? 11'd1 : exp_b;

        sig_a = (exp_a == 11'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
        sig_b = (exp_b == 11'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

        mant_a = {sig_a, 3'b000};
        mant_b = {sig_b, 3'b000};

        sign_large      = 1'b0;
        sign_small      = 1'b0;
        exp_large       = 11'd0;
        exp_small       = 11'd0;
        mant_large      = 56'd0;
        mant_small      = 56'd0;
        sig_large_cmp   = 53'd0;
        sig_small_cmp   = 53'd0;
        exp_diff        = 11'd0;
        mant_small_shifted = 56'd0;

        add_sum         = 57'd0;
        mant_post       = 56'd0;
        exp_post        = 11'd0;
        sign_post       = 1'b0;

        round_up        = 1'b0;
        rounded_sig_ext = 54'd0;
        sig_final       = 53'd0;

        //--------------------------------------------------------------------------
        // Special-case handling
        //--------------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Quiet NaN
            s = {1'b0, 11'h7FF, 1'b1, 51'd0};
        end else if (a_is_inf && b_is_inf) begin
            if (sign_a != sign_b) begin
                // inf + (-inf) = NaN
                s = {1'b0, 11'h7FF, 1'b1, 51'd0};
            end else begin
                // inf + inf = inf
                s = {sign_a, 11'h7FF, 52'd0};
            end
        end else if (a_is_inf) begin
            s = {sign_a, 11'h7FF, 52'd0};
        end else if (b_is_inf) begin
            s = {sign_b, 11'h7FF, 52'd0};
        end else if (a_is_zero && b_is_zero) begin
            // Return +0 for opposite signed zeros; otherwise preserve common sign
            s = {(sign_a & sign_b), 11'd0, 52'd0};
        end else if (a_is_zero) begin
            s = b;
        end else if (b_is_zero) begin
            s = a;
        end else begin
            //--------------------------------------------------------------------------
            // Magnitude compare and swap so that operand "large" has greater magnitude
            //--------------------------------------------------------------------------
            if ((eff_exp_a > eff_exp_b) || ((eff_exp_a == eff_exp_b) && (sig_a >= sig_b))) begin
                sign_large    = sign_a;
                sign_small    = sign_b;
                exp_large     = eff_exp_a;
                exp_small     = eff_exp_b;
                mant_large    = mant_a;
                mant_small    = mant_b;
                sig_large_cmp = sig_a;
                sig_small_cmp = sig_b;
            end else begin
                sign_large    = sign_b;
                sign_small    = sign_a;
                exp_large     = eff_exp_b;
                exp_small     = eff_exp_a;
                mant_large    = mant_b;
                mant_small    = mant_a;
                sig_large_cmp = sig_b;
                sig_small_cmp = sig_a;
            end

            // Align smaller operand
            exp_diff = exp_large - exp_small;
            mant_small_shifted = shr_sticky_56(mant_small, exp_diff);

            //--------------------------------------------------------------------------
            // Add/Subtract significands
            //--------------------------------------------------------------------------
            sign_post = sign_large;
            exp_post  = exp_large;

            if (sign_large == sign_small) begin
                // Same sign => addition
                add_sum = {1'b0, mant_large} + {1'b0, mant_small_shifted};

                if (add_sum[56]) begin
                    // Right shift by 1 with sticky preservation
                    mant_post    = add_sum[56:1];
                    mant_post[0] = mant_post[0] | add_sum[0];
                    exp_post     = exp_large + 11'd1;
                end else begin
                    mant_post = add_sum[55:0];
                end
            end else begin
                // Different signs => subtraction
                mant_post = mant_large - mant_small_shifted;

                if (mant_post == 56'd0) begin
                    // Exact cancellation => +0
                    s = 64'd0;
                end else begin
                    // Normalize left until hidden bit reaches position or exponent reaches 1
                    for (i = 0; i < 55; i = i + 1) begin
                        if ((mant_post[55] == 1'b0) && (exp_post > 11'd1)) begin
                            mant_post = mant_post << 1;
                            exp_post  = exp_post - 11'd1;
                        end
                    end

                    //--------------------------------------------------------------------------
                    // Round to nearest even
                    // mant_post format: [55]=hidden, [54:3]=fraction, [2]=G, [1]=R, [0]=S
                    //--------------------------------------------------------------------------
                    round_up = mant_post[2] & (mant_post[1] | mant_post[0] | mant_post[3]);

                    rounded_sig_ext = {1'b0, mant_post[55:3]} + {53'd0, round_up};

                    // Handle rounding overflow
                    if (rounded_sig_ext[53]) begin
                        sig_final = rounded_sig_ext[53:1];
                        exp_post  = exp_post + 11'd1;
                    end else begin
                        sig_final = rounded_sig_ext[52:0];
                    end

                    //--------------------------------------------------------------------------
                    // Pack result
                    //--------------------------------------------------------------------------
                    if (sig_final == 53'd0) begin
                        s = 64'd0;
                    end else if (exp_post >= 11'h7FF) begin
                        // Overflow => infinity
                        s = {sign_post, 11'h7FF, 52'd0};
                    end else if (exp_post > 11'd1) begin
                        // Normal result
                        s = {sign_post, exp_post, sig_final[51:0]};
                    end else begin
                        // exp_post == 1:
                        // If hidden bit is 1, this is the smallest normal binade.
                        // If hidden bit is 0, it is subnormal.
                        if (sig_final[52]) begin
                            s = {sign_post, 11'd1, sig_final[51:0]};
                        end else begin
                            s = {sign_post, 11'd0, sig_final[51:0]};
                        end
                    end
                end
            end

            //--------------------------------------------------------------------------
            // Addition path packing (only if result not already assigned by exact cancellation)
            //--------------------------------------------------------------------------
            if (!((sign_large != sign_small) && (mant_large - mant_small_shifted == 56'd0))) begin
                if (sign_large == sign_small) begin
                    // Normalize in case result is subnormal/normal already aligned.
                    // For addition, only right-normalization is needed for carry, which is done above.

                    // Round to nearest even
                    round_up = mant_post[2] & (mant_post[1] | mant_post[0] | mant_post[3]);

                    rounded_sig_ext = {1'b0, mant_post[55:3]} + {53'd0, round_up};

                    // Handle rounding overflow
                    if (rounded_sig_ext[53]) begin
                        sig_final = rounded_sig_ext[53:1];
                        exp_post  = exp_post + 11'd1;
                    end else begin
                        sig_final = rounded_sig_ext[52:0];
                    end

                    // Pack result
                    if (sig_final == 53'd0) begin
                        s = 64'd0;
                    end else if (exp_post >= 11'h7FF) begin
                        // Overflow => infinity
                        s = {sign_post, 11'h7FF, 52'd0};
                    end else if (exp_post > 11'd1) begin
                        // Normal result
                        s = {sign_post, exp_post, sig_final[51:0]};
                    end else begin
                        // exp_post == 1 => either smallest normal or subnormal
                        if (sig_final[52]) begin
                            s = {sign_post, 11'd1, sig_final[51:0]};
                        end else begin
                            s = {sign_post, 11'd0, sig_final[51:0]};
                        end
                    end
                end
            end
        end
    end

endmodule