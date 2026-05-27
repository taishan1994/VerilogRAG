// Half-precision (IEEE-754 binary16) floating-point adder
// Module: fp_adder_16bit
module fp_adder_16bit (
    input  [15:0] a,
    input  [15:0] b,
    output [15:0] s
);

    //--------------------------------------------------------------------------
    // Internal registers
    //--------------------------------------------------------------------------
    reg [15:0] s_reg;
    assign s = s_reg;

    reg        sign_a, sign_b;
    reg [4:0]  exp_a, exp_b;
    reg [9:0]  frac_a, frac_b;

    reg        a_is_zero, b_is_zero;
    reg        a_is_sub,  b_is_sub;
    reg        a_is_inf,  b_is_inf;
    reg        a_is_nan,  b_is_nan;

    reg        big_sign, small_sign;
    reg [4:0]  big_exp,  small_exp;       // effective exponent: subnormal uses 1
    reg [10:0] big_mant, small_mant;      // hidden bit included for normals

    reg [14:0] big_ext, small_ext;
    reg [14:0] small_ext_aligned;
    reg [14:0] res_ext;

    reg        res_sign;
    reg [5:0]  res_exp;                   // one extra bit for overflow handling

    reg [4:0]  exp_eff_a, exp_eff_b;
    reg [4:0]  shift_amt;

    reg        round_inc;

    integer i;

    //--------------------------------------------------------------------------
    // Right shift with sticky-bit jamming for 15-bit values
    //--------------------------------------------------------------------------
    function [14:0] shift_right_sticky15;
        input [14:0] in_val;
        input [4:0]  shamt;
        reg   [14:0] tmp;
        reg          sticky;
        integer      k;
        begin
            tmp    = in_val;
            sticky = 1'b0;

            if (shamt == 0) begin
                shift_right_sticky15 = in_val;
            end else begin
                for (k = 0; k < 15; k = k + 1) begin
                    if (k < shamt) begin
                        sticky = sticky | tmp[0];
                        tmp    = {1'b0, tmp[14:1]};
                    end
                end
                tmp[0] = tmp[0] | sticky;
                shift_right_sticky15 = tmp;
            end
        end
    endfunction

    //--------------------------------------------------------------------------
    // Combinational floating-point addition
    //--------------------------------------------------------------------------
    always @* begin
        // Default
        s_reg = 16'h0000;

        // Unpack inputs
        sign_a = a[15];
        exp_a  = a[14:10];
        frac_a = a[9:0];

        sign_b = b[15];
        exp_b  = b[14:10];
        frac_b = b[9:0];

        // Classify inputs
        a_is_zero = (exp_a == 5'd0)  && (frac_a == 10'd0);
        b_is_zero = (exp_b == 5'd0)  && (frac_b == 10'd0);

        a_is_sub  = (exp_a == 5'd0)  && (frac_a != 10'd0);
        b_is_sub  = (exp_b == 5'd0)  && (frac_b != 10'd0);

        a_is_inf  = (exp_a == 5'd31) && (frac_a == 10'd0);
        b_is_inf  = (exp_b == 5'd31) && (frac_b == 10'd0);

        a_is_nan  = (exp_a == 5'd31) && (frac_a != 10'd0);
        b_is_nan  = (exp_b == 5'd31) && (frac_b != 10'd0);

        //--------------------------------------------------------------------------
        // Special-case handling
        //--------------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Quiet NaN
            s_reg = 16'h7E00;
        end else if (a_is_inf && b_is_inf) begin
            if (sign_a != sign_b) begin
                // inf + (-inf) = NaN
                s_reg = 16'h7E00;
            end else begin
                s_reg = {sign_a, 5'h1F, 10'h000};
            end
        end else if (a_is_inf) begin
            s_reg = {sign_a, 5'h1F, 10'h000};
        end else if (b_is_inf) begin
            s_reg = {sign_b, 5'h1F, 10'h000};
        end else if (a_is_zero && b_is_zero) begin
            // Return -0 only if both are -0, otherwise +0
            s_reg = {sign_a & sign_b, 15'd0};
        end else if (a_is_zero) begin
            s_reg = b;
        end else if (b_is_zero) begin
            s_reg = a;
        end else begin
            //--------------------------------------------------------------------------
            // Prepare effective exponents and mantissas
            // For subnormals, use effective exponent = 1 and hidden bit = 0
            //--------------------------------------------------------------------------
            exp_eff_a = (exp_a == 5'd0) ? 5'd1 : exp_a;
            exp_eff_b = (exp_b == 5'd0) ? 5'd1 : exp_b;

            // Mantissas with hidden bit
            // normal:    1.frac
            // subnormal: 0.frac
            //--------------------------------------------------------------------------
            // Order operands by magnitude: big >= small
            //--------------------------------------------------------------------------
            if ((exp_eff_a > exp_eff_b) ||
                ((exp_eff_a == exp_eff_b) &&
                 ({(exp_a != 5'd0), frac_a} >= {(exp_b != 5'd0), frac_b}))) begin
                big_sign   = sign_a;
                big_exp    = exp_eff_a;
                big_mant   = (exp_a == 5'd0) ? {1'b0, frac_a} : {1'b1, frac_a};

                small_sign = sign_b;
                small_exp  = exp_eff_b;
                small_mant = (exp_b == 5'd0) ? {1'b0, frac_b} : {1'b1, frac_b};
            end else begin
                big_sign   = sign_b;
                big_exp    = exp_eff_b;
                big_mant   = (exp_b == 5'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

                small_sign = sign_a;
                small_exp  = exp_eff_a;
                small_mant = (exp_a == 5'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
            end

            // Extend mantissas with 3 rounding bits
            big_ext   = {1'b0, big_mant,   3'b000};   // hidden bit target at bit[13]
            small_ext = {1'b0, small_mant, 3'b000};

            // Align smaller operand
            shift_amt = big_exp - small_exp;
            small_ext_aligned = shift_right_sticky15(small_ext, shift_amt);

            // Initialize result
            res_sign = big_sign;
            res_exp  = {1'b0, big_exp};

            //--------------------------------------------------------------------------
            // Add/Subtract significands
            //--------------------------------------------------------------------------
            if (big_sign == small_sign) begin
                // Same sign: addition
                res_ext = big_ext + small_ext_aligned;

                // Normalize right if carry-out
                if (res_ext[14]) begin
                    res_ext = shift_right_sticky15(res_ext, 5'd1);
                    res_exp = res_exp + 6'd1;
                end
            end else begin
                // Different signs: subtraction
                res_ext = big_ext - small_ext_aligned;

                // Exact cancellation -> +0
                if (res_ext == 15'd0) begin
                    s_reg = 16'h0000;
                end else begin
                    // Normalize left until hidden bit reaches bit[13], but do not
                    // go below effective exponent 1 (subnormal boundary)
                    for (i = 0; i < 13; i = i + 1) begin
                        if ((res_ext[13] == 1'b0) && (res_exp > 6'd1)) begin
                            res_ext = res_ext << 1;
                            res_exp = res_exp - 6'd1;
                        end
                    end

                    //--------------------------------------------------------------------------
                    // Round to nearest even using guard/round/sticky bits [2:0]
                    //--------------------------------------------------------------------------
                    round_inc = res_ext[2] & (res_ext[1] | res_ext[0] | res_ext[3]);
                    if (round_inc) begin
                        res_ext = res_ext + 15'd8;
                    end

                    // Handle rounding overflow
                    if (res_ext[14]) begin
                        res_ext = shift_right_sticky15(res_ext, 5'd1);
                        res_exp = res_exp + 6'd1;
                    end

                    //--------------------------------------------------------------------------
                    // Pack result
                    //--------------------------------------------------------------------------
                    if (res_exp >= 6'd31) begin
                        // Overflow -> infinity
                        s_reg = {res_sign, 5'h1F, 10'h000};
                    end else if (res_ext[13]) begin
                        // Normal result
                        s_reg = {res_sign, res_exp[4:0], res_ext[12:3]};
                    end else begin
                        // Subnormal result
                        if (res_ext[12:3] == 10'd0)
                            s_reg = 16'h0000;
                        else
                            s_reg = {res_sign, 5'd0, res_ext[12:3]};
                    end
                end
            end

            //--------------------------------------------------------------------------
            // Same-sign result packing path
            //--------------------------------------------------------------------------
            if (big_sign == small_sign) begin
                // Round to nearest even
                round_inc = res_ext[2] & (res_ext[1] | res_ext[0] | res_ext[3]);
                if (round_inc) begin
                    res_ext = res_ext + 15'd8;
                end

                // Handle rounding overflow
                if (res_ext[14]) begin
                    res_ext = shift_right_sticky15(res_ext, 5'd1);
                    res_exp = res_exp + 6'd1;
                end

                // Pack
                if (res_exp >= 6'd31) begin
                    // Overflow -> infinity
                    s_reg = {res_sign, 5'h1F, 10'h000};
                end else if (res_ext[13]) begin
                    // Normal result
                    s_reg = {res_sign, res_exp[4:0], res_ext[12:3]};
                end else begin
                    // Subnormal result
                    if (res_ext[12:3] == 10'd0)
                        s_reg = 16'h0000;
                    else
                        s_reg = {res_sign, 5'd0, res_ext[12:3]};
                end
            end
        end
    end

endmodule