// Half-precision (IEEE-754 binary16) floating-point adder
// Module: fp_adder_16bit
// Inputs : a[15:0], b[15:0]
// Output : s[15:0]
// Rounding mode: round-to-nearest-even

module fp_adder_16bit (
    input  [15:0] a,
    input  [15:0] b,
    output reg [15:0] s
);

    // --------------------------------------------------------------------
    // Right shift with sticky-bit generation for a 14-bit significand:
    // format = [integer_or_hidden_bit : fraction(10) : guard : round : sticky]
    // --------------------------------------------------------------------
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
                shift_right_sticky14 = 14'd0;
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

    // --------------------------------------------------------------------
    // Internal registers
    // --------------------------------------------------------------------
    reg        sign_a, sign_b;
    reg [4:0]  exp_a, exp_b;
    reg [9:0]  frac_a, frac_b;

    reg        a_is_zero, b_is_zero;
    reg        a_is_inf,  b_is_inf;
    reg        a_is_nan,  b_is_nan;

    reg [10:0] mant_a, mant_b;              // 1.frac for normal, 0.frac for subnormal
    reg [13:0] mant_ext_a, mant_ext_b;      // significand plus GRS bits
    reg [4:0]  exp_eff_a, exp_eff_b;        // subnormal uses effective exponent 1

    reg        sign_large, sign_small;
    reg [4:0]  exp_large, exp_small;
    reg [13:0] mant_large, mant_small;
    reg [4:0]  exp_diff;
    reg [13:0] mant_small_shifted;

    reg        sign_res;
    reg [4:0]  exp_res_eff;
    reg [13:0] sig_res;

    reg [14:0] add_res;
    reg [13:0] sub_res;

    reg        guard_bit, round_bit, sticky_bit, lsb_bit;
    reg        round_inc;
    reg [10:0] frac_round_pre;
    reg [11:0] frac_round_post;             // 1 extra bit for rounding overflow
    reg [10:0] frac_final;

    integer    i;
    integer    lead_pos;
    integer    shift_left;

    always @* begin
        // Default output
        s = 16'h0000;

        // Unpack fields
        sign_a = a[15];
        exp_a  = a[14:10];
        frac_a = a[9:0];

        sign_b = b[15];
        exp_b  = b[14:10];
        frac_b = b[9:0];

        // Classify inputs
        a_is_zero = (exp_a == 5'd0)  && (frac_a == 10'd0);
        b_is_zero = (exp_b == 5'd0)  && (frac_b == 10'd0);

        a_is_inf  = (exp_a == 5'h1F) && (frac_a == 10'd0);
        b_is_inf  = (exp_b == 5'h1F) && (frac_b == 10'd0);

        a_is_nan  = (exp_a == 5'h1F) && (frac_a != 10'd0);
        b_is_nan  = (exp_b == 5'h1F) && (frac_b != 10'd0);

        // Default internal values
        mant_a            = 11'd0;
        mant_b            = 11'd0;
        mant_ext_a        = 14'd0;
        mant_ext_b        = 14'd0;
        exp_eff_a         = 5'd0;
        exp_eff_b         = 5'd0;
        sign_large        = 1'b0;
        sign_small        = 1'b0;
        exp_large         = 5'd0;
        exp_small         = 5'd0;
        mant_large        = 14'd0;
        mant_small        = 14'd0;
        exp_diff          = 5'd0;
        mant_small_shifted= 14'd0;
        sign_res          = 1'b0;
        exp_res_eff       = 5'd0;
        sig_res           = 14'd0;
        add_res           = 15'd0;
        sub_res           = 14'd0;
        guard_bit         = 1'b0;
        round_bit         = 1'b0;
        sticky_bit        = 1'b0;
        lsb_bit           = 1'b0;
        round_inc         = 1'b0;
        frac_round_pre    = 11'd0;
        frac_round_post   = 12'd0;
        frac_final        = 11'd0;
        lead_pos          = -1;
        shift_left        = 0;

        // ----------------------------------------------------------------
        // Special-case handling
        // ----------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Canonical quiet NaN
            s = 16'h7E00;
        end else if (a_is_inf && b_is_inf) begin
            if (sign_a != sign_b)
                s = 16'h7E00;                   // +inf + -inf = NaN
            else
                s = {sign_a, 5'h1F, 10'd0};
        end else if (a_is_inf) begin
            s = {sign_a, 5'h1F, 10'd0};
        end else if (b_is_inf) begin
            s = {sign_b, 5'h1F, 10'd0};
        end else if (a_is_zero && b_is_zero) begin
            // Exact zero: return +0
            s = 16'h0000;
        end else if (a_is_zero) begin
            s = b;
        end else if (b_is_zero) begin
            s = a;
        end else begin
            // ------------------------------------------------------------
            // Build significands and effective exponents
            // ------------------------------------------------------------
            mant_a     = (exp_a == 5'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
            mant_b     = (exp_b == 5'd0) ? {1'b0, frac_b} : {1'b1, frac_b};
            mant_ext_a = {mant_a, 3'b000};
            mant_ext_b = {mant_b, 3'b000};
            exp_eff_a  = (exp_a == 5'd0) ? 5'd1 : exp_a;
            exp_eff_b  = (exp_b == 5'd0) ? 5'd1 : exp_b;

            // ------------------------------------------------------------
            // Select operand with larger magnitude
            // ------------------------------------------------------------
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

            sign_res    = sign_large;
            exp_res_eff = exp_large;

            // ------------------------------------------------------------
            // Add/subtract significands
            // ------------------------------------------------------------
            if (sign_large == sign_small) begin
                // Same-sign addition
                add_res = {1'b0, mant_large} + {1'b0, mant_small_shifted};

                if (add_res[14]) begin
                    // Carry-out -> shift right by 1 and jam dropped bit
                    sig_res      = add_res[14:1];
                    sig_res[0]   = sig_res[0] | add_res[0];
                    exp_res_eff  = exp_large + 5'd1;
                end else begin
                    sig_res      = add_res[13:0];
                    exp_res_eff  = exp_large;
                end
            end else begin
                // Different-sign subtraction
                if ((exp_diff == 0) && (mant_large == mant_small_shifted)) begin
                    sig_res      = 14'd0;      // exact cancellation
                    exp_res_eff  = 5'd0;
                    sign_res     = 1'b0;
                end else begin
                    sub_res      = mant_large - mant_small_shifted;
                    sig_res      = sub_res;
                    exp_res_eff  = exp_large;

                    // Normalize left until MSB reaches bit[13] or exponent reaches 1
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

            // ------------------------------------------------------------
            // Final rounding and packing
            // ------------------------------------------------------------
            if (sig_res == 14'd0) begin
                s = 16'h0000;
            end else begin
                // Round-to-nearest-even
                guard_bit   = sig_res[2];
                round_bit   = sig_res[1];
                sticky_bit  = sig_res[0];
                lsb_bit     = sig_res[3];

                round_inc      = guard_bit && (round_bit || sticky_bit || lsb_bit);
                frac_round_pre = sig_res[13:3];
                frac_round_post= {1'b0, frac_round_pre} + {{11{1'b0}}, round_inc};

                // Rounding overflow: 1.111... rounds to 10.000...
                if (frac_round_post[11]) begin
                    frac_final   = frac_round_post[11:1];
                    exp_res_eff  = exp_res_eff + 5'd1;
                end else begin
                    frac_final   = frac_round_post[10:0];
                end

                // Pack result
                if (exp_res_eff >= 5'h1F) begin
                    // Overflow to infinity
                    s = {sign_res, 5'h1F, 10'd0};
                end else if (exp_res_eff > 5'd1) begin
                    // Normal number
                    s = {sign_res, exp_res_eff, frac_final[9:0]};
                end else begin
                    // Effective exponent is 1:
                    // frac_final[10]=1 => minimum normal
                    // frac_final[10]=0 => subnormal
                    if (frac_final[10])
                        s = {sign_res, 5'd1, frac_final[9:0]};
                    else
                        s = {sign_res, 5'd0, frac_final[9:0]};
                end
            end
        end
    end

endmodule