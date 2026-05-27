module fp_adder_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] s
);

    // -------------------------------------------------------------------------
    // Helper: right shift with sticky-bit generation.
    // Input mantissa format uses 24 significant bits plus 3 GRS bits:
    //   [26]    : hidden/integer bit for normal numbers
    //   [25:3]  : fraction/significand bits
    //   [2]     : guard
    //   [1]     : round
    //   [0]     : sticky
    // Any non-zero bits shifted out are OR-ed into bit[0].
    // -------------------------------------------------------------------------
    function [26:0] shift_right_sticky27;
        input [26:0] value;
        input [7:0]  shamt;
        integer k;
        reg [26:0] tmp;
        reg sticky;
        begin
            if (shamt == 8'd0) begin
                tmp = value;
            end
            else if (shamt >= 8'd27) begin
                tmp = 27'd0;
                tmp[0] = |value;
            end
            else begin
                tmp    = value >> shamt;
                sticky = 1'b0;
                for (k = 0; k < 27; k = k + 1) begin
                    if ((k < shamt) && value[k])
                        sticky = 1'b1;
                end
                tmp[0] = tmp[0] | sticky;
            end
            shift_right_sticky27 = tmp;
        end
    endfunction

    // Unpacked fields
    reg        a_sign, b_sign;
    reg [7:0]  a_exp,  b_exp;
    reg [22:0] a_frac, b_frac;

    // Effective exponent and mantissa with hidden bit + GRS extension
    reg [7:0]  a_exp_eff, b_exp_eff;
    reg [26:0] a_man,     b_man;

    // Magnitude-ordered operands
    reg        large_sign, small_sign;
    reg [7:0]  large_exp,  small_exp;
    reg [26:0] large_man,  small_man;

    // Alignment and arithmetic
    reg [7:0]  exp_diff;
    reg [26:0] small_man_shifted;
    reg        res_sign;
    reg [7:0]  res_exp;
    reg [26:0] res_man;
    reg [27:0] res_man_ext;
    reg [27:0] round_ext;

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
        a_man             = 27'd0;
        b_man             = 27'd0;

        large_sign        = 1'b0;
        small_sign        = 1'b0;
        large_exp         = 8'd0;
        small_exp         = 8'd0;
        large_man         = 27'd0;
        small_man         = 27'd0;

        exp_diff          = 8'd0;
        small_man_shifted = 27'd0;

        res_sign          = 1'b0;
        res_exp           = 8'd0;
        res_man           = 27'd0;
        res_man_ext       = 28'd0;
        round_ext         = 28'd0;

        // Build effective exponent and mantissa.
        // For subnormal numbers, effective exponent is 1 and hidden bit is 0.
        a_exp_eff = (a_exp == 8'd0) ? 8'd1 : a_exp;
        b_exp_eff = (b_exp == 8'd0) ? 8'd1 : b_exp;
        a_man     = (a_exp == 8'd0) ? {1'b0, a_frac, 3'b000} : {1'b1, a_frac, 3'b000};
        b_man     = (b_exp == 8'd0) ? {1'b0, b_frac, 3'b000} : {1'b1, b_frac, 3'b000};

        // ---------------------------------------------------------------------
        // IEEE-754 special cases
        // ---------------------------------------------------------------------

        // NaN handling: return canonical quiet NaN
        if ((a_exp == 8'hFF && a_frac != 23'd0) ||
            (b_exp == 8'hFF && b_frac != 23'd0)) begin
            s = {1'b0, 8'hFF, 23'h400000};
        end
        // Infinity handling
        else if ((a_exp == 8'hFF) && (b_exp == 8'hFF)) begin
            // +inf + -inf = NaN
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
            // Exact zero result: return +0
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
            // Order operands by magnitude so subtraction never goes negative.
            // Compare effective exponent first, then significand magnitude.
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
            // Align the smaller operand using sticky-bit aware shifting.
            // -----------------------------------------------------------------
            exp_diff          = large_exp - small_exp;
            small_man_shifted = shift_right_sticky27(small_man, exp_diff);

            // -----------------------------------------------------------------
            // Add or subtract aligned significands.
            // -----------------------------------------------------------------
            res_exp  = large_exp;
            res_sign = large_sign;

            if (large_sign == small_sign) begin
                // Same sign => addition
                res_man_ext = {1'b0, large_man} + {1'b0, small_man_shifted};

                // If carry-out exists, normalize right by one and increment exp.
                if (res_man_ext[27]) begin
                    res_man    = res_man_ext[27:1];
                    res_man[0] = res_man[0] | res_man_ext[0];
                    res_exp    = res_exp + 8'd1;
                end
                else begin
                    res_man = res_man_ext[26:0];
                end
            end
            else begin
                // Different signs => subtraction
                res_man_ext = {1'b0, large_man} - {1'b0, small_man_shifted};
                res_man     = res_man_ext[26:0];

                // Exact cancellation
                if (res_man == 27'd0) begin
                    s = 32'd0;
                end
                else begin
                    // Left-normalize while result is still normalizable.
                    // Stop at exponent 1 so subnormal results are preserved.
                    for (i = 0; i < 26; i = i + 1) begin
                        if ((res_man[26] == 1'b0) && (res_exp > 8'd1)) begin
                            res_man = res_man << 1;
                            res_exp = res_exp - 8'd1;
                        end
                    end

                    // ---------------------------------------------------------
                    // Round to nearest, ties to even.
                    // Keep bits [25:3], use [2:0] as G/R/S.
                    // ---------------------------------------------------------
                    if (res_man[2] && (res_man[1] || res_man[0] || res_man[3])) begin
                        round_ext = {1'b0, res_man} + 28'd8;

                        if (round_ext[27]) begin
                            res_man = round_ext[27:1];
                            res_exp = res_exp + 8'd1;
                        end
                        else begin
                            res_man = round_ext[26:0];
                        end
                    end

                    // ---------------------------------------------------------
                    // Pack result
                    // ---------------------------------------------------------
                    if (res_exp >= 8'hFF) begin
                        s = {res_sign, 8'hFF, 23'd0};
                    end
                    else if ((res_exp == 8'd1) && (res_man[26] == 1'b0)) begin
                        s = {res_sign, 8'd0, res_man[25:3]};
                    end
                    else begin
                        s = {res_sign, res_exp, res_man[25:3]};
                    end
                end
            end

            // -----------------------------------------------------------------
            // Common post-processing path for same-sign addition and
            // non-zero different-sign subtraction results.
            // -----------------------------------------------------------------
            if (!((large_sign != small_sign) && (res_man == 27'd0))) begin
                if (res_man != 27'd0) begin
                    // Round to nearest, ties to even.
                    if (res_man[2] && (res_man[1] || res_man[0] || res_man[3])) begin
                        round_ext = {1'b0, res_man} + 28'd8;

                        if (round_ext[27]) begin
                            res_man = round_ext[27:1];
                            res_exp = res_exp + 8'd1;
                        end
                        else begin
                            res_man = round_ext[26:0];
                        end
                    end

                    // Pack final result
                    if (res_exp >= 8'hFF) begin
                        s = {res_sign, 8'hFF, 23'd0};
                    end
                    else if ((res_exp == 8'd1) && (res_man[26] == 1'b0)) begin
                        s = {res_sign, 8'd0, res_man[25:3]};
                    end
                    else begin
                        s = {res_sign, res_exp, res_man[25:3]};
                    end
                end
            end
        end
    end

endmodule