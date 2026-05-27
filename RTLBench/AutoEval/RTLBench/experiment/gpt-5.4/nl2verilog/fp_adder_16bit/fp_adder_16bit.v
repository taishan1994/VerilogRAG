module fp_adder_16bit (
    a,
    b,
    s
);

input  [15:0] a;
input  [15:0] b;
output [15:0] s;
reg    [15:0] s;

// -----------------------------------------------------------------------------
// Half-precision floating-point adder (IEEE754 binary16)
// Format: [15] sign, [14:10] exponent, [9:0] fraction
// Rounding: round-to-nearest-even
// Handles: zero, subnormal, normal, infinity, NaN
// -----------------------------------------------------------------------------

// Right shift with sticky-bit generation.
// Input/output significand format uses 14 bits:
// {hidden_bit, frac[9:0], guard, round, sticky}
function [13:0] rshift_sticky_14;
    input [13:0] in_val;
    input integer shamt;
    integer i;
    reg [13:0] tmp;
    reg sticky;
begin
    if (shamt <= 0) begin
        rshift_sticky_14 = in_val;
    end else if (shamt >= 14) begin
        rshift_sticky_14 = 14'b0;
        if (|in_val) begin
            rshift_sticky_14[0] = 1'b1;
        end
    end else begin
        tmp    = in_val >> shamt;
        sticky = 1'b0;
        for (i = 0; i < 14; i = i + 1) begin
            if ((i < shamt) && in_val[i]) begin
                sticky = 1'b1;
            end
        end
        tmp[0] = tmp[0] | sticky;
        rshift_sticky_14 = tmp;
    end
end
endfunction

reg        sign_a;
reg        sign_b;
reg [4:0]  exp_a;
reg [4:0]  exp_b;
reg [9:0]  frac_a;
reg [9:0]  frac_b;

reg        a_is_zero;
reg        b_is_zero;
reg        a_is_sub;
reg        b_is_sub;
reg        a_is_inf;
reg        b_is_inf;
reg        a_is_nan;
reg        b_is_nan;

reg [5:0]  exp_a_eff;
reg [5:0]  exp_b_eff;
reg [13:0] sig_a;
reg [13:0] sig_b;

reg        sign_large;
reg        sign_small;
reg [5:0]  exp_large;
reg [5:0]  exp_small;
reg [13:0] sig_large;
reg [13:0] sig_small;
reg [13:0] sig_small_shifted;

reg [14:0] add_sum;
reg [13:0] sub_diff;
reg [13:0] sig_norm;
reg [5:0]  exp_norm;
reg        sign_res;

reg        round_inc;
reg [10:0] mant_pre;
reg [11:0] mant_round;
reg [10:0] mant_final;
reg [4:0]  exp_field;
reg [9:0]  frac_field;

always @(*) begin
    // Default output
    s = 16'h0000;

    // Unpack inputs
    sign_a = a[15];
    sign_b = b[15];
    exp_a  = a[14:10];
    exp_b  = b[14:10];
    frac_a = a[9:0];
    frac_b = b[9:0];

    // Classify operands
    a_is_zero = (exp_a == 5'd0)  && (frac_a == 10'd0);
    b_is_zero = (exp_b == 5'd0)  && (frac_b == 10'd0);
    a_is_sub  = (exp_a == 5'd0)  && (frac_a != 10'd0);
    b_is_sub  = (exp_b == 5'd0)  && (frac_b != 10'd0);
    a_is_inf  = (exp_a == 5'h1f) && (frac_a == 10'd0);
    b_is_inf  = (exp_b == 5'h1f) && (frac_b == 10'd0);
    a_is_nan  = (exp_a == 5'h1f) && (frac_a != 10'd0);
    b_is_nan  = (exp_b == 5'h1f) && (frac_b != 10'd0);

    // -------------------------------------------------------------------------
    // Special case handling
    // -------------------------------------------------------------------------
    if (a_is_nan || b_is_nan) begin
        // Quiet NaN
        s = 16'h7e00;
    end else if (a_is_inf && b_is_inf) begin
        if (sign_a != sign_b) begin
            // inf + (-inf) = NaN
            s = 16'h7e00;
        end else begin
            s = {sign_a, 5'h1f, 10'd0};
        end
    end else if (a_is_inf) begin
        s = {sign_a, 5'h1f, 10'd0};
    end else if (b_is_inf) begin
        s = {sign_b, 5'h1f, 10'd0};
    end else if (a_is_zero && b_is_zero) begin
        // +0 + -0 => +0 for round-to-nearest-even
        s = {(sign_a & sign_b), 15'd0};
    end else if (a_is_zero) begin
        s = b;
    end else if (b_is_zero) begin
        s = a;
    end else begin
        // ---------------------------------------------------------------------
        // Build effective exponent and extended significand
        // For subnormal: exponent is treated as 1, hidden bit = 0
        // For normal   : hidden bit = 1
        // Extra 3 LSBs are G/R/S bits for rounding
        // ---------------------------------------------------------------------
        exp_a_eff = (exp_a == 5'd0) ? 6'd1 : {1'b0, exp_a};
        exp_b_eff = (exp_b == 5'd0) ? 6'd1 : {1'b0, exp_b};

        sig_a = (exp_a == 5'd0) ? {1'b0, frac_a, 3'b000} : {1'b1, frac_a, 3'b000};
        sig_b = (exp_b == 5'd0) ? {1'b0, frac_b, 3'b000} : {1'b1, frac_b, 3'b000};

        // ---------------------------------------------------------------------
        // Select operand with larger magnitude
        // ---------------------------------------------------------------------
        if ((exp_a_eff > exp_b_eff) || ((exp_a_eff == exp_b_eff) && (sig_a >= sig_b))) begin
            sign_large = sign_a;
            sign_small = sign_b;
            exp_large  = exp_a_eff;
            exp_small  = exp_b_eff;
            sig_large  = sig_a;
            sig_small  = sig_b;
        end else begin
            sign_large = sign_b;
            sign_small = sign_a;
            exp_large  = exp_b_eff;
            exp_small  = exp_a_eff;
            sig_large  = sig_b;
            sig_small  = sig_a;
        end

        // Align smaller operand
        sig_small_shifted = rshift_sticky_14(sig_small, exp_large - exp_small);

        // Initialize
        sig_norm = 14'd0;
        exp_norm = exp_large;
        sign_res = sign_large;

        // ---------------------------------------------------------------------
        // Add/subtract significands depending on sign
        // ---------------------------------------------------------------------
        if (sign_large == sign_small) begin
            // Same sign: add
            add_sum = {1'b0, sig_large} + {1'b0, sig_small_shifted};

            if (add_sum[14]) begin
                // Normalize right by 1 with sticky preservation
                sig_norm    = add_sum[14:1];
                sig_norm[0] = sig_norm[0] | add_sum[0];
                exp_norm    = exp_large + 6'd1;
            end else begin
                sig_norm = add_sum[13:0];
                exp_norm = exp_large;
            end
        end else begin
            // Different signs: subtract smaller magnitude from larger magnitude
            sub_diff = sig_large - sig_small_shifted;

            if (sub_diff == 14'd0) begin
                // Exact cancellation
                sig_norm = 14'd0;
                exp_norm = 6'd0;
                sign_res = 1'b0;
            end else begin
                sig_norm = sub_diff;
                exp_norm = exp_large;

                // Normalize left while result is still normalizable
                while ((sig_norm[13] == 1'b0) && (exp_norm > 6'd1)) begin
                    sig_norm = sig_norm << 1;
                    exp_norm = exp_norm - 6'd1;
                end
            end
        end

        // ---------------------------------------------------------------------
        // Final zero check after arithmetic
        // ---------------------------------------------------------------------
        if (sig_norm == 14'd0) begin
            s = 16'h0000;
        end else begin
            // -----------------------------------------------------------------
            // Round to nearest even using G/R/S bits
            // mant_pre = {hidden, fraction[9:0]}
            // -----------------------------------------------------------------
            mant_pre  = sig_norm[13:3];
            round_inc = sig_norm[2] && (sig_norm[1] || sig_norm[0] || sig_norm[3]);
            mant_round = {1'b0, mant_pre} + {11'd0, round_inc};

            // Handle carry from rounding
            if (mant_round[11]) begin
                mant_final = mant_round[11:1];
                exp_norm   = exp_norm + 6'd1;
            end else begin
                mant_final = mant_round[10:0];
            end

            // -----------------------------------------------------------------
            // Pack result
            // exp_norm meaning:
            //   >1 : normal candidate
            //   =1 : can be normal if hidden bit is 1, else subnormal
            // -----------------------------------------------------------------
            if (exp_norm >= 6'd31) begin
                // Overflow => infinity
                s = {sign_res, 5'h1f, 10'd0};
            end else begin
                if (exp_norm > 6'd1) begin
                    exp_field  = exp_norm[4:0];
                    frac_field = mant_final[9:0];
                    s = {sign_res, exp_field, frac_field};
                end else begin
                    // exp_norm == 1 or less
                    if (mant_final[10]) begin
                        // Became/remains smallest normal
                        exp_field  = 5'd1;
                        frac_field = mant_final[9:0];
                        s = {sign_res, exp_field, frac_field};
                    end else begin
                        // Subnormal
                        exp_field  = 5'd0;
                        frac_field = mant_final[9:0];
                        s = {sign_res, exp_field, frac_field};
                    end
                end
            end
        end
    end
end

endmodule