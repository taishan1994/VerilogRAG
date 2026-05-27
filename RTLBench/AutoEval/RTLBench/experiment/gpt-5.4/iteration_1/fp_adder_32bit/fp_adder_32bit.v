module fp_adder_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] s
);

    // Unpacked operand fields
    reg        a_sign, b_sign;
    reg [7:0]  a_exp,  b_exp;
    reg [22:0] a_frac, b_frac;

    // Effective exponent/mantissa used for alignment and arithmetic.
    // For subnormal numbers, exponent is treated as 1 and hidden bit is 0.
    reg [7:0]  a_exp_eff, b_exp_eff;
    reg [23:0] a_man,     b_man;

    // Magnitude-ordered operands
    reg        large_sign, small_sign;
    reg [7:0]  large_exp,  small_exp;
    reg [23:0] large_man,  small_man;

    // Aligned mantissas and intermediate result
    reg [7:0]  exp_diff;
    reg [23:0] small_man_shifted;
    reg        res_sign;
    reg [7:0]  res_exp;
    reg [24:0] res_man;

    // Loop variable for normalization
    integer i;

    always @(*) begin
        // ---------------------------------------------------------------------
        // Default assignments
        // ---------------------------------------------------------------------
        s                 = 32'd0;
        a_sign            = a[31];
        b_sign            = b[31];
        a_exp             = a[30:23];
        b_exp             = b[30:23];
        a_frac            = a[22:0];
        b_frac            = b[22:0];
        a_exp_eff         = 8'd0;
        b_exp_eff         = 8'd0;
        a_man             = 24'd0;
        b_man             = 24'd0;
        large_sign        = 1'b0;
        small_sign        = 1'b0;
        large_exp         = 8'd0;
        small_exp         = 8'd0;
        large_man         = 24'd0;
        small_man         = 24'd0;
        exp_diff          = 8'd0;
        small_man_shifted = 24'd0;
        res_sign          = 1'b0;
        res_exp           = 8'd0;
        res_man           = 25'd0;

        // Build effective exponent and mantissa
        a_exp_eff = (a_exp == 8'd0) ? 8'd1 : a_exp;
        b_exp_eff = (b_exp == 8'd0) ? 8'd1 : b_exp;
        a_man     = (a_exp == 8'd0) ? {1'b0, a_frac} : {1'b1, a_frac};
        b_man     = (b_exp == 8'd0) ? {1'b0, b_frac} : {1'b1, b_frac};

        // ---------------------------------------------------------------------
        // IEEE-754 special cases
        // ---------------------------------------------------------------------

        // NaN propagation: return a quiet NaN
        if ((a_exp == 8'hFF && a_frac != 23'd0) ||
            (b_exp == 8'hFF && b_frac != 23'd0)) begin
            s = {1'b0, 8'hFF, 23'h400000};
        end
        // Infinity handling
        else if ((a_exp == 8'hFF) && (b_exp == 8'hFF)) begin
            // +inf + -inf = NaN, otherwise infinity with common sign
            if (a_sign != b_sign)
                s = {1'b0, 8'hFF, 23'h400000};
            else
                s = {a_sign, 8'hFF, 23'd0};
        end
        else if (a_exp == 8'hFF) begin
            s = {a_sign, 8'hFF, 23'd0};
        end
        else if (b_exp == 8'hFF) begin
            s = {b_sign, 8'hFF, 23'd0};
        end
        // Zero shortcuts
        else if ((a_exp == 8'd0) && (a_frac == 23'd0) &&
                 (b_exp == 8'd0) && (b_frac == 23'd0)) begin
            // Return +0 for exact zero result
            s = 32'd0;
        end
        else if ((a_exp == 8'd0) && (a_frac == 23'd0)) begin
            s = b;
        end
        else if ((b_exp == 8'd0) && (b_frac == 23'd0)) begin
            s = a;
        end
        else begin
            // -----------------------------------------------------------------
            // Order operands by magnitude: larger first
            // -----------------------------------------------------------------
            if ((a_exp_eff > b_exp_eff) ||
                ((a_exp_eff == b_exp_eff) && (a_man >= b_man))) begin
                large_sign = a_sign;
                large_exp  = a_exp_eff;
                large_man  = a_man;
                small_sign = b_sign;
                small_exp  = b_exp_eff;
                small_man  = b_man;
            end
            else begin
                large_sign = b_sign;
                large_exp  = b_exp_eff;
                large_man  = b_man;
                small_sign = a_sign;
                small_exp  = a_exp_eff;
                small_man  = a_man;
            end

            // -----------------------------------------------------------------
            // Align smaller mantissa
            // -----------------------------------------------------------------
            exp_diff = large_exp - small_exp;
            if (exp_diff >= 8'd24)
                small_man_shifted = 24'd0;
            else
                small_man_shifted = small_man >> exp_diff;

            // -----------------------------------------------------------------
            // Add/subtract mantissas
            // -----------------------------------------------------------------
            res_exp  = large_exp;
            res_sign = large_sign;

            if (large_sign == small_sign) begin
                res_man = {1'b0, large_man} + {1'b0, small_man_shifted};
            end
            else begin
                res_man = {1'b0, large_man} - {1'b0, small_man_shifted};
            end

            // -----------------------------------------------------------------
            // Normalize result
            // -----------------------------------------------------------------
            if (res_man == 25'd0) begin
                s = 32'd0;
            end
            else begin
                // Addition carry-out: shift right and increment exponent
                if (res_man[24]) begin
                    res_man = res_man >> 1;
                    res_exp = res_exp + 8'd1;
                end
                else begin
                    // Left-normalize after subtraction.
                    // Stop at exponent 1 so subnormal results are preserved.
                    for (i = 0; i < 23; i = i + 1) begin
                        if ((res_man[23] == 1'b0) && (res_exp > 8'd1)) begin
                            res_man = res_man << 1;
                            res_exp = res_exp - 8'd1;
                        end
                    end
                end

                // -----------------------------------------------------------------
                // Pack final IEEE-754 result
                // -----------------------------------------------------------------
                if (res_exp >= 8'hFF) begin
                    // Overflow to infinity
                    s = {res_sign, 8'hFF, 23'd0};
                end
                else if ((res_exp == 8'd1) && (res_man[23] == 1'b0)) begin
                    // Subnormal result
                    s = {res_sign, 8'd0, res_man[22:0]};
                end
                else begin
                    // Normal result
                    s = {res_sign, res_exp, res_man[22:0]};
                end
            end
        end
    end

endmodule