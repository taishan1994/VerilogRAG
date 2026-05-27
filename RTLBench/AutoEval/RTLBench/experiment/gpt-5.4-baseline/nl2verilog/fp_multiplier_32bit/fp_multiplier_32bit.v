module fp_multiplier_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] p
);

    // ------------------------------------------------------------------------
    // Field extraction
    // ------------------------------------------------------------------------
    wire        a_sign = a[31];
    wire [7:0]  a_exp  = a[30:23];
    wire [22:0] a_frac = a[22:0];

    wire        b_sign = b[31];
    wire [7:0]  b_exp  = b[30:23];
    wire [22:0] b_frac = b[22:0];

    // ------------------------------------------------------------------------
    // Classification
    // ------------------------------------------------------------------------
    wire a_is_nan  = (a_exp == 8'hFF) && (a_frac != 23'd0);
    wire a_is_inf  = (a_exp == 8'hFF) && (a_frac == 23'd0);
    wire a_is_zero = (a_exp == 8'd0)  && (a_frac == 23'd0);

    wire b_is_nan  = (b_exp == 8'hFF) && (b_frac != 23'd0);
    wire b_is_inf  = (b_exp == 8'hFF) && (b_frac == 23'd0);
    wire b_is_zero = (b_exp == 8'd0)  && (b_frac == 23'd0);

    // ------------------------------------------------------------------------
    // Internal registers
    // ------------------------------------------------------------------------
    reg        sign_p;
    reg [23:0] sig_a;
    reg [23:0] sig_b;
    reg [47:0] product;
    reg [47:0] norm_prod;
    reg [47:0] sub_shifted;

    reg [23:0] sig24;
    reg [24:0] sig25;
    reg [23:0] sig24_rounded;

    reg [22:0] frac_pre;
    reg [23:0] frac24;

    reg        guard_bit;
    reg        round_bit;
    reg        sticky_bit;
    reg        round_inc;
    reg        sticky_extra;

    integer    exp_eff_a;
    integer    exp_eff_b;
    integer    result_exp;
    integer    msb_pos;
    integer    shift_amt;
    integer    i;

    // ------------------------------------------------------------------------
    // Combinational IEEE-754 single-precision multiplier
    // Rounding mode: round to nearest, ties to even
    // ------------------------------------------------------------------------
    always @* begin
        // Defaults
        p            = 32'd0;
        sign_p       = a_sign ^ b_sign;
        sig_a        = 24'd0;
        sig_b        = 24'd0;
        product      = 48'd0;
        norm_prod    = 48'd0;
        sub_shifted  = 48'd0;
        sig24        = 24'd0;
        sig25        = 25'd0;
        sig24_rounded= 24'd0;
        frac_pre     = 23'd0;
        frac24       = 24'd0;
        guard_bit    = 1'b0;
        round_bit    = 1'b0;
        sticky_bit   = 1'b0;
        round_inc    = 1'b0;
        sticky_extra = 1'b0;
        exp_eff_a    = 0;
        exp_eff_b    = 0;
        result_exp   = 0;
        msb_pos      = -1;
        shift_amt    = 0;

        // --------------------------------------------------------------------
        // Special-case handling
        // --------------------------------------------------------------------
        if (a_is_nan || b_is_nan) begin
            // Quiet NaN
            p = 32'h7FC00000;
        end
        else if ((a_is_inf && b_is_zero) || (b_is_inf && a_is_zero)) begin
            // Invalid operation: infinity * zero = NaN
            p = 32'h7FC00000;
        end
        else if (a_is_inf || b_is_inf) begin
            // Infinity result
            p = {sign_p, 8'hFF, 23'd0};
        end
        else if (a_is_zero || b_is_zero) begin
            // Signed zero
            p = {sign_p, 31'd0};
        end
        else begin
            // ----------------------------------------------------------------
            // Finite, non-zero operands
            // For subnormals, effective exponent is 1 and hidden bit is 0
            // For normals, effective exponent is exp and hidden bit is 1
            // ----------------------------------------------------------------
            sig_a     = (a_exp == 8'd0) ? {1'b0, a_frac} : {1'b1, a_frac};
            sig_b     = (b_exp == 8'd0) ? {1'b0, b_frac} : {1'b1, b_frac};
            exp_eff_a = (a_exp == 8'd0) ? 1 : a_exp;
            exp_eff_b = (b_exp == 8'd0) ? 1 : b_exp;

            // 24x24 significand multiply
            product = sig_a * sig_b;

            if (product == 48'd0) begin
                p = {sign_p, 31'd0};
            end
            else begin
                // ------------------------------------------------------------
                // Find MSB position of product
                // ------------------------------------------------------------
                msb_pos = -1;
                for (i = 47; i >= 0; i = i - 1) begin
                    if ((msb_pos == -1) && product[i]) begin
                        msb_pos = i;
                    end
                end

                // ------------------------------------------------------------
                // Normalize so leading 1 is at bit 46
                // product can only require a right shift of 1 when bit 47 is 1
                // ------------------------------------------------------------
                if (msb_pos == 47) begin
                    norm_prod = product >> 1;
                    // Preserve sticky information from lost bit
                    if (product[0])
                        norm_prod[0] = 1'b1;
                    result_exp = exp_eff_a + exp_eff_b - 127 + 1;
                end
                else begin
                    norm_prod  = product << (46 - msb_pos);
                    result_exp = exp_eff_a + exp_eff_b - 127 - (46 - msb_pos);
                end

                // ------------------------------------------------------------
                // Overflow to infinity
                // ------------------------------------------------------------
                if (result_exp >= 255) begin
                    p = {sign_p, 8'hFF, 23'd0};
                end
                // ------------------------------------------------------------
                // Normal result
                // ------------------------------------------------------------
                else if (result_exp > 0) begin
                    // 24-bit significand including hidden bit
                    sig24      = norm_prod[46:23];
                    guard_bit  = norm_prod[22];
                    round_bit  = norm_prod[21];
                    sticky_bit = |norm_prod[20:0];

                    // Round to nearest, ties to even
                    round_inc = guard_bit && (round_bit || sticky_bit || sig24[0]);
                    sig25     = {1'b0, sig24} + round_inc;

                    // Handle rounding overflow: 1.111... -> 10.000...
                    if (sig25[24]) begin
                        result_exp = result_exp + 1;
                        sig24_rounded = 24'h800000; // 1.000000...
                    end
                    else begin
                        sig24_rounded = sig25[23:0];
                    end

                    if (result_exp >= 255) begin
                        p = {sign_p, 8'hFF, 23'd0};
                    end
                    else begin
                        p = {sign_p, result_exp[7:0], sig24_rounded[22:0]};
                    end
                end
                // ------------------------------------------------------------
                // Subnormal or underflow result
                // ------------------------------------------------------------
                else begin
                    // Shift right further so exponent becomes 0
                    // If result_exp == 0, shift by 1
                    shift_amt = 1 - result_exp;

                    sticky_extra = 1'b0;
                    sub_shifted  = 48'd0;

                    if (shift_amt >= 48) begin
                        sub_shifted  = 48'd0;
                        sticky_extra = |norm_prod;
                    end
                    else begin
                        sub_shifted = norm_prod >> shift_amt;
                        for (i = 0; i < shift_amt; i = i + 1) begin
                            sticky_extra = sticky_extra | norm_prod[i];
                        end
                        if (sticky_extra)
                            sub_shifted[0] = 1'b1;
                    end

                    // For subnormal numbers there is no hidden bit.
                    frac_pre   = sub_shifted[45:23];
                    guard_bit  = sub_shifted[22];
                    round_bit  = sub_shifted[21];
                    sticky_bit = |sub_shifted[20:0];

                    round_inc = guard_bit && (round_bit || sticky_bit || frac_pre[0]);
                    frac24    = {1'b0, frac_pre} + round_inc;

                    // Rounding can promote a subnormal to the smallest normal
                    if (frac24[23]) begin
                        p = {sign_p, 8'd1, 23'd0};
                    end
                    else begin
                        p = {sign_p, 8'd0, frac24[22:0]};
                    end
                end
            end
        end
    end

endmodule