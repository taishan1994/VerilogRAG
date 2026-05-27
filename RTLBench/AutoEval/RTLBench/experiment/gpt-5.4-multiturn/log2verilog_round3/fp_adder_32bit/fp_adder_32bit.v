module fp_adder_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] s
);

    // ------------------------------------------------------------------------
    // Helper: right shift with sticky-bit jam for a 27-bit value.
    // If any shifted-out bit is '1', the LSB of the shifted result is forced '1'.
    // ------------------------------------------------------------------------
    function [26:0] rshift_sticky27;
        input [26:0] val;
        input [7:0]  shamt;
        integer k;
        reg [26:0] tmp;
        reg sticky;
    begin
        tmp    = val;
        sticky = 1'b0;

        if (shamt >= 8'd27) begin
            rshift_sticky27 = {26'd0, |val};
        end else if (shamt == 8'd0) begin
            rshift_sticky27 = val;
        end else begin
            tmp = val >> shamt;
            sticky = 1'b0;
            for (k = 0; k < 27; k = k + 1) begin
                if (k < shamt)
                    sticky = sticky | val[k];
            end
            tmp[0] = tmp[0] | sticky;
            rshift_sticky27 = tmp;
        end
    end
    endfunction

    // ------------------------------------------------------------------------
    // Internal signals/regs
    // ------------------------------------------------------------------------
    reg        sign_a, sign_b;
    reg [7:0]  exp_a, exp_b;
    reg [22:0] frac_a, frac_b;

    reg        a_is_zero, b_is_zero;
    reg        a_is_inf,  b_is_inf;
    reg        a_is_nan,  b_is_nan;
    reg        a_is_sub,  b_is_sub;

    reg [23:0] mant_a, mant_b;     // 24-bit significand including hidden bit if normal
    reg [7:0]  expa_eff, expb_eff; // effective exponent: 1 for subnormal/zero, else exp field

    reg        sign_l, sign_s;     // larger/smaller magnitude operand sign
    reg [7:0]  exp_l, exp_s;
    reg [23:0] mant_l, mant_s;

    reg [7:0]  exp_diff;

    reg [26:0] ext_l, ext_s;
    reg [26:0] ext_s_shifted;
    reg [27:0] sum_ext;
    reg [26:0] norm_ext;

    reg        sign_res;
    reg [7:0]  exp_res;

    reg [24:0] mant_round;
    reg        guard_bit, round_bit, sticky_bit;

    integer i;

    always @* begin
        // --------------------------------------------------------------------
        // Default decode
        // --------------------------------------------------------------------
        sign_a = a[31];
        exp_a  = a[30:23];
        frac_a = a[22:0];

        sign_b = b[31];
        exp_b  = b[30:23];
        frac_b = b[22:0];

        a_is_zero = (exp_a == 8'd0) && (frac_a == 23'd0);
        b_is_zero = (exp_b == 8'd0) && (frac_b == 23'd0);

        a_is_inf  = (exp_a == 8'hFF) && (frac_a == 23'd0);
        b_is_inf  = (exp_b == 8'hFF) && (frac_b == 23'd0);

        a_is_nan  = (exp_a == 8'hFF) && (frac_a != 23'd0);
        b_is_nan  = (exp_b == 8'hFF) && (frac_b != 23'd0);

        a_is_sub  = (exp_a == 8'd0) && (frac_a != 23'd0);
        b_is_sub  = (exp_b == 8'd0) && (frac_b != 23'd0);

        mant_a   = (exp_a == 8'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
        mant_b   = (exp_b == 8'd0) ? {1'b0, frac_b} : {1'b1, frac_b};
        expa_eff = (exp_a == 8'd0) ? 8'd1 : exp_a;
        expb_eff = (exp_b == 8'd0) ? 8'd1 : exp_b;

        // defaults
        sign_l       = 1'b0;
        sign_s       = 1'b0;
        exp_l        = 8'd0;
        exp_s        = 8'd0;
        mant_l       = 24'd0;
        mant_s       = 24'd0;
        exp_diff     = 8'd0;
        ext_l        = 27'd0;
        ext_s        = 27'd0;
        ext_s_shifted= 27'd0;
        sum_ext      = 28'd0;
        norm_ext     = 27'd0;
        sign_res     = 1'b0;
        exp_res      = 8'd0;
        mant_round   = 25'd0;
        guard_bit    = 1'b0;
        round_bit    = 1'b0;
        sticky_bit   = 1'b0;

        // --------------------------------------------------------------------
        // Special cases
        // --------------------------------------------------------------------
        if (a_is_nan) begin
            // Quiet NaN, preserve payload when possible
            s = {1'b0, 8'hFF, (frac_a[22] ? frac_a : {1'b1, frac_a[21:0]})};
        end else if (b_is_nan) begin
            s = {1'b0, 8'hFF, (frac_b[22] ? frac_b : {1'b1, frac_b[21:0]})};
        end else if (a_is_inf && b_is_inf && (sign_a != sign_b)) begin
            // inf + (-inf) = NaN
            s = {1'b0, 8'hFF, 23'h400000};
        end else if (a_is_inf) begin
            s = {sign_a, 8'hFF, 23'd0};
        end else if (b_is_inf) begin
            s = {sign_b, 8'hFF, 23'd0};
        end else if (a_is_zero && b_is_zero) begin
            // For exact zero result, choose +0 for mixed signs
            s = {(sign_a & sign_b), 8'd0, 23'd0};
        end else if (a_is_zero) begin
            s = b;
        end else if (b_is_zero) begin
            s = a;
        end else begin
            // ----------------------------------------------------------------
            // Choose operand with larger magnitude
            // ----------------------------------------------------------------
            if ((expa_eff > expb_eff) || ((expa_eff == expb_eff) && (mant_a >= mant_b))) begin
                sign_l = sign_a;
                exp_l  = expa_eff;
                mant_l = mant_a;

                sign_s = sign_b;
                exp_s  = expb_eff;
                mant_s = mant_b;
            end else begin
                sign_l = sign_b;
                exp_l  = expb_eff;
                mant_l = mant_b;

                sign_s = sign_a;
                exp_s  = expa_eff;
                mant_s = mant_a;
            end

            exp_diff = exp_l - exp_s;

            // Extend with GRS bits
            ext_l = {mant_l, 3'b000};
            ext_s = {mant_s, 3'b000};

            // Align smaller operand with sticky-bit jam
            ext_s_shifted = rshift_sticky27(ext_s, exp_diff);

            // ----------------------------------------------------------------
            // Add/Subtract significands
            // ----------------------------------------------------------------
            sign_res = sign_l;
            exp_res  = exp_l;

            if (sign_l == sign_s) begin
                // Same sign => add
                sum_ext = {1'b0, ext_l} + {1'b0, ext_s_shifted};

                if (sum_ext[27]) begin
                    // Right shift by 1, jam shifted-out bit into sticky
                    norm_ext    = sum_ext[27:1];
                    norm_ext[0] = norm_ext[0] | sum_ext[0];
                    exp_res     = exp_l + 8'd1;
                end else begin
                    norm_ext = sum_ext[26:0];
                end
            end else begin
                // Different signs => subtract smaller magnitude from larger
                sum_ext = {1'b0, ext_l} - {1'b0, ext_s_shifted};
                norm_ext = sum_ext[26:0];

                // Exact cancellation
                if (norm_ext == 27'd0) begin
                    s = 32'd0;
                end else begin
                    // Normalize left while result is not normalized and exponent > 1
                    for (i = 0; i < 26; i = i + 1) begin
                        if ((norm_ext[26] == 1'b0) && (exp_res > 8'd1)) begin
                            norm_ext = norm_ext << 1;
                            exp_res  = exp_res - 8'd1;
                        end
                    end

                    // --------------------------------------------------------
                    // Round to nearest even
                    // --------------------------------------------------------
                    guard_bit  = norm_ext[2];
                    round_bit  = norm_ext[1];
                    sticky_bit = norm_ext[0];

                    mant_round = {1'b0, norm_ext[26:3]};
                    if (guard_bit && (round_bit || sticky_bit || mant_round[0])) begin
                        mant_round = mant_round + 25'd1;
                    end

                    // Rounding can convert subnormal to normal or expand normal
                    if (mant_round[24]) begin
                        mant_round = mant_round >> 1;
                        exp_res    = exp_res + 8'd1;
                    end

                    // --------------------------------------------------------
                    // Pack result
                    // --------------------------------------------------------
                    if (exp_res >= 8'hFF) begin
                        s = {sign_res, 8'hFF, 23'd0};
                    end else if ((exp_res == 8'd1) && (mant_round[23] == 1'b0)) begin
                        // Subnormal result
                        s = {sign_res, 8'd0, mant_round[22:0]};
                    end else begin
                        // Normal result
                        s = {sign_res, exp_res, mant_round[22:0]};
                    end
                end
            end

            // ----------------------------------------------------------------
            // Common rounding/packing path for addition or non-zero subtraction
            // ----------------------------------------------------------------
            if (!((sign_l != sign_s) && (sum_ext[26:0] == 27'd0))) begin
                guard_bit  = norm_ext[2];
                round_bit  = norm_ext[1];
                sticky_bit = norm_ext[0];

                mant_round = {1'b0, norm_ext[26:3]};
                if (guard_bit && (round_bit || sticky_bit || mant_round[0])) begin
                    mant_round = mant_round + 25'd1;
                end

                // Handle mantissa overflow after rounding
                if (mant_round[24]) begin
                    mant_round = mant_round >> 1;
                    exp_res    = exp_res + 8'd1;
                end

                if (exp_res >= 8'hFF) begin
                    // Overflow => infinity
                    s = {sign_res, 8'hFF, 23'd0};
                end else if ((exp_res == 8'd1) && (mant_round[23] == 1'b0)) begin
                    // Subnormal
                    s = {sign_res, 8'd0, mant_round[22:0]};
                end else begin
                    // Normal
                    s = {sign_res, exp_res, mant_round[22:0]};
                end
            end
        end
    end

endmodule