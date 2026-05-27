module fp_adder_64bit (
    a,
    b,
    s
);

    input  [63:0] a;
    input  [63:0] b;
    output reg [63:0] s;

    // Canonical quiet NaN
    localparam [63:0] QNAN = 64'h7ff8_0000_0000_0000;

    //--------------------------------------------------------------------------
    // Function: right shift with sticky-bit generation
    // Keeps bit[0] as sticky after shifting.
    //--------------------------------------------------------------------------
    function [55:0] shift_right_sticky56;
        input [55:0] in;
        input [10:0] sh;
        integer k;
        reg [55:0] tmp;
        reg sticky_bit;
    begin
        tmp = 56'd0;
        sticky_bit = 1'b0;

        if (sh >= 11'd56) begin
            tmp = 56'd0;
            tmp[0] = |in;
        end
        else begin
            tmp = in >> sh;
            sticky_bit = 1'b0;
            for (k = 0; k < 56; k = k + 1) begin
                if ((k < sh) && in[k])
                    sticky_bit = 1'b1;
            end
            tmp[0] = tmp[0] | sticky_bit;
        end

        shift_right_sticky56 = tmp;
    end
    endfunction

    //--------------------------------------------------------------------------
    // Internal signals/regs
    //--------------------------------------------------------------------------
    reg        sign_a, sign_b;
    reg [10:0] exp_a, exp_b;
    reg [51:0] frac_a, frac_b;

    reg        a_is_zero, b_is_zero;
    reg        a_is_inf,  b_is_inf;
    reg        a_is_nan,  b_is_nan;

    reg [10:0] exp_a_eff, exp_b_eff;
    reg [52:0] mant_a, mant_b;

    reg        big_sign, small_sign;
    reg [10:0] big_exp_eff, small_exp_eff;
    reg [52:0] big_mant, small_mant;

    reg [10:0] exp_diff;
    reg [55:0] big_ext, small_ext, small_shifted;
    reg [56:0] add_sub_ext;

    reg        result_sign;
    reg [10:0] result_exp_eff;
    reg [55:0] result_mant_ext;

    reg [52:0] mant_pre;
    reg [53:0] mant_rounded_ext;
    reg        guard_bit, round_bit, sticky_bit;
    reg        round_inc;

    integer i;

    //--------------------------------------------------------------------------
    // Combinational floating-point adder
    //--------------------------------------------------------------------------
    always @* begin
        // Default output
        s = 64'd0;

        // Decode inputs
        sign_a = a[63];
        exp_a  = a[62:52];
        frac_a = a[51:0];

        sign_b = b[63];
        exp_b  = b[62:52];
        frac_b = b[51:0];

        // Classify inputs
        a_is_zero = (exp_a == 11'd0) && (frac_a == 52'd0);
        b_is_zero = (exp_b == 11'd0) && (frac_b == 52'd0);

        a_is_inf  = (exp_a == 11'h7ff) && (frac_a == 52'd0);
        b_is_inf  = (exp_b == 11'h7ff) && (frac_b == 52'd0);

        a_is_nan  = (exp_a == 11'h7ff) && (frac_a != 52'd0);
        b_is_nan  = (exp_b == 11'h7ff) && (frac_b != 52'd0);

        // Effective exponent for alignment:
        // subnormal exponent is treated as 1
        exp_a_eff = (exp_a == 11'd0) ? 11'd1 : exp_a;
        exp_b_eff = (exp_b == 11'd0) ? 11'd1 : exp_b;

        // Mantissas with hidden bit for normals
        mant_a = (exp_a == 11'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
        mant_b = (exp_b == 11'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

        // Defaults for datapath regs
        big_sign       = 1'b0;
        small_sign     = 1'b0;
        big_exp_eff    = 11'd0;
        small_exp_eff  = 11'd0;
        big_mant       = 53'd0;
        small_mant     = 53'd0;
        exp_diff       = 11'd0;
        big_ext        = 56'd0;
        small_ext      = 56'd0;
        small_shifted  = 56'd0;
        add_sub_ext    = 57'd0;
        result_sign    = 1'b0;
        result_exp_eff = 11'd0;
        result_mant_ext= 56'd0;
        mant_pre       = 53'd0;
        mant_rounded_ext = 54'd0;
        guard_bit      = 1'b0;
        round_bit      = 1'b0;
        sticky_bit     = 1'b0;
        round_inc      = 1'b0;

        //--------------------------------------------------------------------------
        // Special-case handling
        //--------------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            s = QNAN;
        end
        else if (a_is_inf && b_is_inf) begin
            // +inf + -inf = NaN
            if (sign_a != sign_b)
                s = QNAN;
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
            // Return +0 for exact zero result
            s = 64'd0;
        end
        else if (a_is_zero) begin
            s = b;
        end
        else if (b_is_zero) begin
            s = a;
        end
        else begin
            //------------------------------------------------------------------
            // Select operand with larger magnitude
            //------------------------------------------------------------------
            if ((exp_a_eff > exp_b_eff) ||
                ((exp_a_eff == exp_b_eff) && (mant_a >= mant_b))) begin
                big_sign      = sign_a;
                big_exp_eff   = exp_a_eff;
                big_mant      = mant_a;
                small_sign    = sign_b;
                small_exp_eff = exp_b_eff;
                small_mant    = mant_b;
            end
            else begin
                big_sign      = sign_b;
                big_exp_eff   = exp_b_eff;
                big_mant      = mant_b;
                small_sign    = sign_a;
                small_exp_eff = exp_a_eff;
                small_mant    = mant_a;
            end

            exp_diff      = big_exp_eff - small_exp_eff;
            big_ext       = {big_mant,   3'b000};
            small_ext     = {small_mant, 3'b000};
            small_shifted = shift_right_sticky56(small_ext, exp_diff);

            result_sign    = big_sign;
            result_exp_eff = big_exp_eff;

            //------------------------------------------------------------------
            // Add or subtract mantissas depending on signs
            //------------------------------------------------------------------
            if (big_sign == small_sign) begin
                // Same sign: addition
                add_sub_ext = {1'b0, big_ext} + {1'b0, small_shifted};

                if (add_sub_ext[56]) begin
                    // Normalize right by 1 after carry out
                    result_mant_ext    = add_sub_ext[56:1];
                    result_mant_ext[0] = add_sub_ext[1] | add_sub_ext[0];
                    result_exp_eff     = big_exp_eff + 11'd1;
                end
                else begin
                    result_mant_ext = add_sub_ext[55:0];
                end
            end
            else begin
                // Different signs: subtraction
                add_sub_ext = {1'b0, big_ext} - {1'b0, small_shifted};

                if (add_sub_ext[55:0] == 56'd0) begin
                    s = 64'd0;
                end
                else begin
                    result_mant_ext = add_sub_ext[55:0];

                    // Normalize left until hidden bit reaches bit[55]
                    // Stop at effective exponent = 1 to allow subnormal result
                    for (i = 0; i < 55; i = i + 1) begin
                        if ((result_mant_ext[55] == 1'b0) && (result_exp_eff > 11'd1)) begin
                            result_mant_ext = result_mant_ext << 1;
                            result_exp_eff  = result_exp_eff - 11'd1;
                        end
                    end

                    // Rounding and packing handled below
                    guard_bit  = result_mant_ext[2];
                    round_bit  = result_mant_ext[1];
                    sticky_bit = result_mant_ext[0];
                    mant_pre   = result_mant_ext[55:3];

                    // Round to nearest, ties to even
                    round_inc = guard_bit && (round_bit || sticky_bit || mant_pre[0]);
                    mant_rounded_ext = {1'b0, mant_pre} + {53'd0, round_inc};

                    // Rounding overflow in mantissa
                    if (mant_rounded_ext[53]) begin
                        mant_pre = mant_rounded_ext[53:1];
                        result_exp_eff = result_exp_eff + 11'd1;
                    end
                    else begin
                        mant_pre = mant_rounded_ext[52:0];
                    end

                    // Final packing
                    if (result_exp_eff >= 11'h7ff) begin
                        s = {result_sign, 11'h7ff, 52'd0};
                    end
                    else if (result_exp_eff > 11'd1) begin
                        s = {result_sign, result_exp_eff, mant_pre[51:0]};
                    end
                    else begin
                        // result_exp_eff == 1
                        if (mant_pre[52])
                            s = {result_sign, 11'd1, mant_pre[51:0]}; // normal
                        else
                            s = {result_sign, 11'd0, mant_pre[51:0]}; // subnormal
                    end
                end
            end

            //------------------------------------------------------------------
            // Common rounding/packing path for addition case
            //------------------------------------------------------------------
            if (big_sign == small_sign) begin
                guard_bit  = result_mant_ext[2];
                round_bit  = result_mant_ext[1];
                sticky_bit = result_mant_ext[0];
                mant_pre   = result_mant_ext[55:3];

                // Round to nearest, ties to even
                round_inc = guard_bit && (round_bit || sticky_bit || mant_pre[0]);
                mant_rounded_ext = {1'b0, mant_pre} + {53'd0, round_inc};

                // Handle mantissa overflow due to rounding
                if (mant_rounded_ext[53]) begin
                    mant_pre = mant_rounded_ext[53:1];
                    result_exp_eff = result_exp_eff + 11'd1;
                end
                else begin
                    mant_pre = mant_rounded_ext[52:0];
                end

                // Pack result
                if (result_exp_eff >= 11'h7ff) begin
                    s = {result_sign, 11'h7ff, 52'd0};
                end
                else if (result_exp_eff > 11'd1) begin
                    s = {result_sign, result_exp_eff, mant_pre[51:0]};
                end
                else begin
                    // result_exp_eff == 1
                    if (mant_pre[52])
                        s = {result_sign, 11'd1, mant_pre[51:0]}; // normal
                    else
                        s = {result_sign, 11'd0, mant_pre[51:0]}; // subnormal
                end
            end
        end
    end

endmodule