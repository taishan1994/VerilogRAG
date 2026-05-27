// Double-precision floating-point adder (IEEE-754, 64-bit)
// Combinational, synthesizable Verilog-2001

module fp_adder_64bit (
    input  [63:0] a,
    input  [63:0] b,
    output [63:0] s
);

    //--------------------------------------------------------------------------
    // Sticky right shift helper:
    // Shifts a 56-bit value right by shamt and ORs all shifted-out bits into LSB.
    //--------------------------------------------------------------------------
    function [55:0] rshift_sticky_56;
        input [55:0] in_val;
        input [11:0] shamt;
        reg   [55:0] tmp;
        reg          sticky;
        integer      j;
        begin
            if (shamt == 0) begin
                rshift_sticky_56 = in_val;
            end else if (shamt >= 56) begin
                rshift_sticky_56 = 56'd0;
                if (|in_val)
                    rshift_sticky_56[0] = 1'b1;
            end else begin
                tmp    = in_val >> shamt;
                sticky = 1'b0;
                for (j = 0; j < 56; j = j + 1) begin
                    if (j < shamt)
                        sticky = sticky | in_val[j];
                end
                tmp[0] = tmp[0] | sticky;
                rshift_sticky_56 = tmp;
            end
        end
    endfunction

    //--------------------------------------------------------------------------
    // Internal signals / registers
    //--------------------------------------------------------------------------
    reg  [63:0] result;
    assign s = result;

    reg         sign_a, sign_b;
    reg  [10:0] exp_a, exp_b;
    reg  [51:0] frac_a, frac_b;

    reg         a_is_nan, b_is_nan;
    reg         a_is_inf, b_is_inf;
    reg         a_is_zero, b_is_zero;
    reg         a_is_sub, b_is_sub;

    reg  [11:0] exp_eff_a, exp_eff_b;    // effective exponent: subnormal uses 1
    reg  [52:0] sig_a, sig_b;            // significand with hidden bit if normal

    reg         sign_big, sign_sml;
    reg  [11:0] exp_big, exp_sml;
    reg  [52:0] sig_big, sig_sml;

    reg  [11:0] exp_diff;

    reg  [55:0] ext_big, ext_sml, ext_sml_shifted;
    reg  [56:0] add_tmp;
    reg  [55:0] norm_ext;

    reg         res_sign;
    reg  [11:0] res_exp_eff;

    reg  [53:0] mant_round;
    reg         round_inc;
    reg  [52:0] mant_final;

    integer     i;

    always @* begin
        // Default
        result = 64'd0;

        // Decode inputs
        sign_a = a[63];
        exp_a  = a[62:52];
        frac_a = a[51:0];

        sign_b = b[63];
        exp_b  = b[62:52];
        frac_b = b[51:0];

        // Classification
        a_is_nan  = (exp_a == 11'h7ff) && (frac_a != 52'd0);
        b_is_nan  = (exp_b == 11'h7ff) && (frac_b != 52'd0);
        a_is_inf  = (exp_a == 11'h7ff) && (frac_a == 52'd0);
        b_is_inf  = (exp_b == 11'h7ff) && (frac_b == 52'd0);
        a_is_zero = (exp_a == 11'd0)   && (frac_a == 52'd0);
        b_is_zero = (exp_b == 11'd0)   && (frac_b == 52'd0);
        a_is_sub  = (exp_a == 11'd0)   && (frac_a != 52'd0);
        b_is_sub  = (exp_b == 11'd0)   && (frac_b != 52'd0);

        // Effective exponents and significands
        exp_eff_a = (exp_a == 11'd0) ? 12'd1 : {1'b0, exp_a};
        exp_eff_b = (exp_b == 11'd0) ? 12'd1 : {1'b0, exp_b};

        sig_a = (exp_a == 11'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
        sig_b = (exp_b == 11'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

        //--------------------------------------------------------------------------
        // Special cases
        //--------------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Canonical quiet NaN
            result = 64'h7ff8_0000_0000_0000;
        end
        else if (a_is_inf && b_is_inf) begin
            // inf + (-inf) = NaN, otherwise inf with matching sign
            if (sign_a != sign_b)
                result = 64'h7ff8_0000_0000_0000;
            else
                result = {sign_a, 11'h7ff, 52'd0};
        end
        else if (a_is_inf) begin
            result = {sign_a, 11'h7ff, 52'd0};
        end
        else if (b_is_inf) begin
            result = {sign_b, 11'h7ff, 52'd0};
        end
        else if (a_is_zero && b_is_zero) begin
            // Prefer +0 unless both are -0
            result = {sign_a & sign_b, 63'd0};
        end
        else if (a_is_zero) begin
            result = b;
        end
        else if (b_is_zero) begin
            result = a;
        end
        else begin
            //--------------------------------------------------------------------------
            // Select operand with larger magnitude
            //--------------------------------------------------------------------------
            if ((exp_eff_a > exp_eff_b) || ((exp_eff_a == exp_eff_b) && (sig_a >= sig_b))) begin
                sign_big = sign_a;
                exp_big  = exp_eff_a;
                sig_big  = sig_a;

                sign_sml = sign_b;
                exp_sml  = exp_eff_b;
                sig_sml  = sig_b;
            end
            else begin
                sign_big = sign_b;
                exp_big  = exp_eff_b;
                sig_big  = sig_b;

                sign_sml = sign_a;
                exp_sml  = exp_eff_a;
                sig_sml  = sig_a;
            end

            exp_diff = exp_big - exp_sml;

            // Extended format: [55:3] = 53-bit significand, [2]=G, [1]=R, [0]=S
            ext_big         = {sig_big, 3'b000};
            ext_sml         = {sig_sml, 3'b000};
            ext_sml_shifted = rshift_sticky_56(ext_sml, exp_diff);

            res_sign    = sign_big;
            res_exp_eff = exp_big;
            norm_ext    = 56'd0;

            //--------------------------------------------------------------------------
            // Add/Subtract significands
            //--------------------------------------------------------------------------
            if (sign_big == sign_sml) begin
                // Same sign => addition
                add_tmp = {1'b0, ext_big} + {1'b0, ext_sml_shifted};

                if (add_tmp[56]) begin
                    // Right shift by 1 with sticky preservation
                    norm_ext[55]   = add_tmp[56];
                    norm_ext[54:2] = add_tmp[55:3];
                    norm_ext[1]    = add_tmp[2];
                    norm_ext[0]    = add_tmp[1] | add_tmp[0];
                    res_exp_eff    = exp_big + 12'd1;
                end
                else begin
                    norm_ext    = add_tmp[55:0];
                    res_exp_eff = exp_big;
                end
            end
            else begin
                // Different signs => subtraction (big - small)
                norm_ext = ext_big - ext_sml_shifted;

                if (norm_ext == 56'd0) begin
                    // Exact cancellation => +0
                    result = 64'd0;
                end
                else begin
                    // Normalize left while possible
                    res_exp_eff = exp_big;
                    for (i = 0; i < 55; i = i + 1) begin
                        if ((norm_ext[55] == 1'b0) && (res_exp_eff > 12'd1) && (norm_ext != 56'd0)) begin
                            norm_ext    = {norm_ext[54:0], 1'b0};
                            res_exp_eff = res_exp_eff - 12'd1;
                        end
                    end

                    // Rounding handled below
                end
            end

            // If exact cancellation already assigned zero, skip packing below
            if (result == 64'd0 && !(sign_big == sign_sml)) begin
                // already zero from exact cancellation
            end
            else begin
                //--------------------------------------------------------------------------
                // Round to nearest even
                //--------------------------------------------------------------------------
                round_inc = norm_ext[2] & (norm_ext[1] | norm_ext[0] | norm_ext[3]);
                mant_round = {1'b0, norm_ext[55:3]} + {53'd0, round_inc};

                if (mant_round[53]) begin
                    // Rounding overflowed mantissa
                    mant_final  = mant_round[53:1];
                    res_exp_eff = res_exp_eff + 12'd1;
                end
                else begin
                    mant_final = mant_round[52:0];
                end

                //--------------------------------------------------------------------------
                // Pack result
                //--------------------------------------------------------------------------
                if (res_exp_eff >= 12'd2047) begin
                    // Overflow => infinity
                    result = {res_sign, 11'h7ff, 52'd0};
                end
                else if (mant_final == 53'd0) begin
                    result = 64'd0;
                end
                else if (res_exp_eff > 12'd1) begin
                    // Normal result
                    result = {res_sign, res_exp_eff[10:0], mant_final[51:0]};
                end
                else begin
                    // res_exp_eff == 1
                    if (mant_final[52]) begin
                        // Still normalized at exponent 1
                        result = {res_sign, 11'd1, mant_final[51:0]};
                    end
                    else begin
                        // Subnormal
                        result = {res_sign, 11'd0, mant_final[51:0]};
                    end
                end
            end
        end
    end

endmodule