module fp_adder_16bit (
    a,
    b,
    s
);

    input  [15:0] a;
    input  [15:0] b;
    output [15:0] s;
    reg    [15:0] s;

    // Input fields
    reg        sign_a, sign_b;
    reg [4:0]  exp_a, exp_b;
    reg [9:0]  frac_a, frac_b;

    // Special-case flags
    reg a_is_zero, b_is_zero;
    reg a_is_inf,  b_is_inf;
    reg a_is_nan,  b_is_nan;

    // Internal unpacked values
    reg [4:0]  exp_a_eff, exp_b_eff;   // effective exponent: subnormal uses 1
    reg [10:0] mant_a, mant_b;         // implicit-bit mantissa

    // Magnitude-ordered operands
    reg        sign_big, sign_small;
    reg [4:0]  exp_big_eff, exp_small_eff;
    reg [10:0] mant_big, mant_small;

    // Arithmetic
    reg [5:0]  exp_diff;
    reg [10:0] mant_small_shifted;
    reg [11:0] mant_sum;
    reg [10:0] mant_diff;
    reg        result_sign;
    reg [5:0]  result_exp_eff;
    reg [10:0] result_mant;

    integer i;

    always @(*) begin
        // Default output
        s = 16'h0000;

        // Decode inputs
        sign_a = a[15];
        exp_a  = a[14:10];
        frac_a = a[9:0];

        sign_b = b[15];
        exp_b  = b[14:10];
        frac_b = b[9:0];

        // Special values
        a_is_zero = (exp_a == 5'd0) && (frac_a == 10'd0);
        b_is_zero = (exp_b == 5'd0) && (frac_b == 10'd0);

        a_is_inf  = (exp_a == 5'd31) && (frac_a == 10'd0);
        b_is_inf  = (exp_b == 5'd31) && (frac_b == 10'd0);

        a_is_nan  = (exp_a == 5'd31) && (frac_a != 10'd0);
        b_is_nan  = (exp_b == 5'd31) && (frac_b != 10'd0);

        // Effective exponents and mantissas
        exp_a_eff = (exp_a == 5'd0) ? 5'd1 : exp_a;
        exp_b_eff = (exp_b == 5'd0) ? 5'd1 : exp_b;

        mant_a = (exp_a == 5'd0) ? {1'b0, frac_a} : {1'b1, frac_a};
        mant_b = (exp_b == 5'd0) ? {1'b0, frac_b} : {1'b1, frac_b};

        // --------------------------------------------------------------------
        // Special-case handling
        // --------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Canonical quiet NaN
            s = 16'h7E00;
        end
        else if (a_is_inf && b_is_inf) begin
            // inf + (-inf) = NaN, otherwise signed infinity
            if (sign_a != sign_b)
                s = 16'h7E00;
            else
                s = {sign_a, 5'h1F, 10'h000};
        end
        else if (a_is_inf) begin
            s = {sign_a, 5'h1F, 10'h000};
        end
        else if (b_is_inf) begin
            s = {sign_b, 5'h1F, 10'h000};
        end
        else if (a_is_zero && b_is_zero) begin
            // Return +0 for exact zero
            s = 16'h0000;
        end
        else if (a_is_zero) begin
            s = b;
        end
        else if (b_is_zero) begin
            s = a;
        end
        else begin
            // ----------------------------------------------------------------
            // Order operands by magnitude
            // ----------------------------------------------------------------
            if ({exp_a_eff, mant_a} >= {exp_b_eff, mant_b}) begin
                sign_big      = sign_a;
                exp_big_eff   = exp_a_eff;
                mant_big      = mant_a;

                sign_small    = sign_b;
                exp_small_eff = exp_b_eff;
                mant_small    = mant_b;
            end
            else begin
                sign_big      = sign_b;
                exp_big_eff   = exp_b_eff;
                mant_big      = mant_b;

                sign_small    = sign_a;
                exp_small_eff = exp_a_eff;
                mant_small    = mant_a;
            end

            // Align smaller mantissa
            exp_diff = exp_big_eff - exp_small_eff;
            if (exp_diff >= 6'd11)
                mant_small_shifted = 11'd0;
            else
                mant_small_shifted = mant_small >> exp_diff;

            // ----------------------------------------------------------------
            // Add or subtract mantissas
            // ----------------------------------------------------------------
            result_sign    = sign_big;
            result_exp_eff = {1'b0, exp_big_eff};
            result_mant    = 11'd0;
            mant_sum       = 12'd0;
            mant_diff      = 11'd0;

            if (sign_big == sign_small) begin
                // Same-sign addition
                mant_sum = {1'b0, mant_big} + {1'b0, mant_small_shifted};

                if (mant_sum[11]) begin
                    // Carry out: renormalize right and increment exponent
                    result_mant    = mant_sum[11:1];
                    result_exp_eff = {1'b0, exp_big_eff} + 6'd1;
                end
                else begin
                    result_mant    = mant_sum[10:0];
                    result_exp_eff = {1'b0, exp_big_eff};
                end
            end
            else begin
                // Different-sign subtraction
                mant_diff = mant_big - mant_small_shifted;

                if (mant_diff == 11'd0) begin
                    // Exact cancellation
                    result_sign    = 1'b0;
                    result_exp_eff = 6'd0;
                    result_mant    = 11'd0;
                end
                else begin
                    result_mant    = mant_diff;
                    result_exp_eff = {1'b0, exp_big_eff};

                    // Normalize left until hidden bit is restored or exponent reaches 1
                    for (i = 0; i < 10; i = i + 1) begin
                        if ((result_mant[10] == 1'b0) && (result_exp_eff > 6'd1)) begin
                            result_mant    = result_mant << 1;
                            result_exp_eff = result_exp_eff - 6'd1;
                        end
                    end
                end
            end

            // ----------------------------------------------------------------
            // Pack result
            // ----------------------------------------------------------------
            if (result_mant == 11'd0) begin
                s = 16'h0000;
            end
            else if (result_exp_eff >= 6'd31) begin
                // Overflow to infinity
                s = {result_sign, 5'h1F, 10'h000};
            end
            else if (result_exp_eff > 6'd1) begin
                // Normal result
                s = {result_sign, result_exp_eff[4:0], result_mant[9:0]};
            end
            else begin
                // result_exp_eff == 1 or 0
                // If hidden bit is present, this is the smallest normal.
                // Otherwise, it is subnormal.
                if (result_mant[10] == 1'b1)
                    s = {result_sign, 5'd1, result_mant[9:0]};
                else
                    s = {result_sign, 5'd0, result_mant[9:0]};
            end
        end
    end

endmodule