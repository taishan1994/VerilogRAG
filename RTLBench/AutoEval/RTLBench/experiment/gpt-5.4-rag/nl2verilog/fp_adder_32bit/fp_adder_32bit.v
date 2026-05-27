module fp_adder_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output [31:0] s
);

    //----------------------------------------------------------------------------
    // Internal registers
    //----------------------------------------------------------------------------
    reg         sign_a, sign_b;
    reg  [7:0]  exp_a, exp_b;
    reg  [22:0] frac_a, frac_b;
    reg  [7:0]  exp_a_eff, exp_b_eff;
    reg  [23:0] mant_a, mant_b;          // includes hidden bit for normal numbers

    reg         sign_big, sign_small;
    reg  [7:0]  exp_big, exp_small;
    reg  [27:0] sig_big, sig_small;      // {mantissa, 3'b000} for G/R/S support
    reg  [27:0] sig_small_shifted;

    reg         sign_res;
    reg  [7:0]  exp_res;
    reg  [27:0] sig_res;
    reg  [28:0] sig_sum;

    reg  [24:0] mant_round_ext;
    reg  [31:0] result;

    reg         guard_bit, round_bit, sticky_bit;
    integer     i;

    //----------------------------------------------------------------------------
    // Right shift with sticky-bit generation
    //----------------------------------------------------------------------------
    function [27:0] shift_right_sticky;
        input [27:0] in_val;
        input [7:0]  shamt;
        reg   [27:0] tmp;
        reg          sticky;
        integer      k;
        begin
            tmp    = in_val;
            sticky = 1'b0;

            if (shamt >= 8'd28) begin
                sticky = |in_val;
                shift_right_sticky = 28'd0;
                shift_right_sticky[0] = sticky;
            end else begin
                for (k = 0; k < 28; k = k + 1) begin
                    if (k < shamt)
                        sticky = sticky | in_val[k];
                end
                tmp = in_val >> shamt;
                tmp[0] = tmp[0] | sticky;
                shift_right_sticky = tmp;
            end
        end
    endfunction

    //----------------------------------------------------------------------------
    // Combinational floating-point addition
    //----------------------------------------------------------------------------
    always @(*) begin
        // Default assignments
        result         = 32'd0;
        sign_a         = a[31];
        sign_b         = b[31];
        exp_a          = a[30:23];
        exp_b          = b[30:23];
        frac_a         = a[22:0];
        frac_b         = b[22:0];
        exp_a_eff      = 8'd0;
        exp_b_eff      = 8'd0;
        mant_a         = 24'd0;
        mant_b         = 24'd0;
        sign_big       = 1'b0;
        sign_small     = 1'b0;
        exp_big        = 8'd0;
        exp_small      = 8'd0;
        sig_big        = 28'd0;
        sig_small      = 28'd0;
        sig_small_shifted = 28'd0;
        sign_res       = 1'b0;
        exp_res        = 8'd0;
        sig_res        = 28'd0;
        sig_sum        = 29'd0;
        mant_round_ext = 25'd0;
        guard_bit      = 1'b0;
        round_bit      = 1'b0;
        sticky_bit     = 1'b0;

        //--------------------------------------------------------------------------
        // Special-case handling: NaN, infinity, zero
        //--------------------------------------------------------------------------
        if ((exp_a == 8'hFF && frac_a != 23'd0) || (exp_b == 8'hFF && frac_b != 23'd0)) begin
            // NaN propagation
            result = 32'h7FC00000;
        end
        else if ((exp_a == 8'hFF) && (exp_b == 8'hFF) && (sign_a != sign_b)) begin
            // +inf + -inf = NaN
            result = 32'h7FC00000;
        end
        else if (exp_a == 8'hFF) begin
            // a is infinity
            result = {sign_a, 8'hFF, 23'd0};
        end
        else if (exp_b == 8'hFF) begin
            // b is infinity
            result = {sign_b, 8'hFF, 23'd0};
        end
        else if ((exp_a == 8'd0) && (frac_a == 23'd0)) begin
            // a is zero
            result = b;
        end
        else if ((exp_b == 8'd0) && (frac_b == 23'd0)) begin
            // b is zero
            result = a;
        end
        else begin
            //----------------------------------------------------------------------
            // Unpack operands
            //----------------------------------------------------------------------
            if (exp_a == 8'd0) begin
                exp_a_eff = 8'd1;
                mant_a    = {1'b0, frac_a};
            end else begin
                exp_a_eff = exp_a;
                mant_a    = {1'b1, frac_a};
            end

            if (exp_b == 8'd0) begin
                exp_b_eff = 8'd1;
                mant_b    = {1'b0, frac_b};
            end else begin
                exp_b_eff = exp_b;
                mant_b    = {1'b1, frac_b};
            end

            //----------------------------------------------------------------------
            // Select operand with greater magnitude
            //----------------------------------------------------------------------
            if ((exp_a_eff > exp_b_eff) || ((exp_a_eff == exp_b_eff) && (mant_a >= mant_b))) begin
                sign_big   = sign_a;
                exp_big    = exp_a_eff;
                sig_big    = {mant_a, 3'b000};

                sign_small = sign_b;
                exp_small  = exp_b_eff;
                sig_small  = {mant_b, 3'b000};
            end else begin
                sign_big   = sign_b;
                exp_big    = exp_b_eff;
                sig_big    = {mant_b, 3'b000};

                sign_small = sign_a;
                exp_small  = exp_a_eff;
                sig_small  = {mant_a, 3'b000};
            end

            //----------------------------------------------------------------------
            // Align smaller operand
            //----------------------------------------------------------------------
            sig_small_shifted = shift_right_sticky(sig_small, exp_big - exp_small);
            exp_res           = exp_big;

            //----------------------------------------------------------------------
            // Add or subtract significands
            //----------------------------------------------------------------------
            if (sign_big == sign_small) begin
                // Same signs -> addition
                sig_sum  = {1'b0, sig_big} + {1'b0, sig_small_shifted};
                sign_res = sign_big;

                if (sig_sum[27]) begin
                    // Normalize right by 1 after carry-out
                    sig_res      = sig_sum[27:0] >> 1;
                    sig_res[0]   = sig_sum[1] | sig_sum[0];
                    exp_res      = exp_big + 1'b1;
                end else begin
                    sig_res      = sig_sum[27:0];
                end
            end else begin
                // Different signs -> subtraction
                sig_res  = sig_big - sig_small_shifted;
                sign_res = sign_big;

                if (sig_res == 28'd0) begin
                    // Exact cancellation
                    result = 32'd0;
                end else begin
                    // Left normalize
                    while ((sig_res[26] == 1'b0) && (exp_res > 8'd1)) begin
                        sig_res = sig_res << 1;
                        exp_res = exp_res - 1'b1;
                    end

                    //------------------------------------------------------------------
                    // Round and pack result
                    //------------------------------------------------------------------
                    if (exp_res >= 8'd255) begin
                        // Overflow -> infinity
                        result = {sign_res, 8'hFF, 23'd0};
                    end
                    else if ((exp_res == 8'd1) && (sig_res[26] == 1'b0)) begin
                        // Subnormal result
                        guard_bit      = sig_res[2];
                        round_bit      = sig_res[1];
                        sticky_bit     = sig_res[0];
                        mant_round_ext = {2'b00, sig_res[25:3]};

                        if (guard_bit && (round_bit || sticky_bit || mant_round_ext[0]))
                            mant_round_ext = mant_round_ext + 1'b1;

                        if (mant_round_ext[23]) begin
                            // Rounded up into minimum normal number
                            result = {sign_res, 8'd1, 23'd0};
                        end else begin
                            result = {sign_res, 8'd0, mant_round_ext[22:0]};
                        end
                    end
                    else begin
                        // Normal result
                        guard_bit      = sig_res[2];
                        round_bit      = sig_res[1];
                        sticky_bit     = sig_res[0];
                        mant_round_ext = {1'b0, sig_res[26:3]};

                        if (guard_bit && (round_bit || sticky_bit || mant_round_ext[0]))
                            mant_round_ext = mant_round_ext + 1'b1;

                        if (mant_round_ext[24]) begin
                            // Rounding caused renormalization
                            mant_round_ext = mant_round_ext >> 1;
                            exp_res        = exp_res + 1'b1;
                        end

                        if (exp_res >= 8'd255)
                            result = {sign_res, 8'hFF, 23'd0};
                        else
                            result = {sign_res, exp_res, mant_round_ext[22:0]};
                    end
                end
            end

            //----------------------------------------------------------------------
            // For same-sign path, or subtraction path when result was not returned
            //----------------------------------------------------------------------
            if (!((sign_big != sign_small) && (sig_res == 28'd0))) begin
                if (sign_big == sign_small) begin
                    if (sig_res == 28'd0) begin
                        result = 32'd0;
                    end else begin
                        if (exp_res >= 8'd255) begin
                            result = {sign_res, 8'hFF, 23'd0};
                        end
                        else begin
                            // Normal or subnormal pack
                            if ((exp_res == 8'd1) && (sig_res[26] == 1'b0)) begin
                                guard_bit      = sig_res[2];
                                round_bit      = sig_res[1];
                                sticky_bit     = sig_res[0];
                                mant_round_ext = {2'b00, sig_res[25:3]};

                                if (guard_bit && (round_bit || sticky_bit || mant_round_ext[0]))
                                    mant_round_ext = mant_round_ext + 1'b1;

                                if (mant_round_ext[23])
                                    result = {sign_res, 8'd1, 23'd0};
                                else
                                    result = {sign_res, 8'd0, mant_round_ext[22:0]};
                            end
                            else begin
                                guard_bit      = sig_res[2];
                                round_bit      = sig_res[1];
                                sticky_bit     = sig_res[0];
                                mant_round_ext = {1'b0, sig_res[26:3]};

                                if (guard_bit && (round_bit || sticky_bit || mant_round_ext[0]))
                                    mant_round_ext = mant_round_ext + 1'b1;

                                if (mant_round_ext[24]) begin
                                    mant_round_ext = mant_round_ext >> 1;
                                    exp_res        = exp_res + 1'b1;
                                end

                                if (exp_res >= 8'd255)
                                    result = {sign_res, 8'hFF, 23'd0};
                                else
                                    result = {sign_res, exp_res, mant_round_ext[22:0]};
                            end
                        end
                    end
                end
            end
        end
    end

    assign s = result;

endmodule