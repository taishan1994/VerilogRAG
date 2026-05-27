module fp_add_normalize (
    input  [7:0]  in_exp,
    input  [24:0] in_man,
    output reg [7:0]  out_exp,
    output reg [24:0] out_man
);
    always @(*) begin
        out_exp = in_exp;
        out_man = in_man;

        // Normalize left after subtraction result.
        if (out_man == 25'd0) begin
            out_exp = 8'd0;
            out_man = 25'd0;
        end else if (out_man[24]) begin
            // Carry-out from addition: shift right and increment exponent.
            out_man = out_man >> 1;
            out_exp = out_exp + 8'd1;
        end else begin
            // Left-normalize while exponent can still be reduced.
            if ((out_man[23] == 1'b0) && (out_exp > 8'd1)) begin
                if (out_man[22]) begin
                    out_man = out_man << 1;
                    out_exp = out_exp - 8'd1;
                end else if (out_man[21]) begin
                    out_man = out_man << 2;
                    out_exp = out_exp - 8'd2;
                end else if (out_man[20]) begin
                    out_man = out_man << 3;
                    out_exp = out_exp - 8'd3;
                end else if (out_man[19]) begin
                    out_man = out_man << 4;
                    out_exp = out_exp - 8'd4;
                end else if (out_man[18]) begin
                    out_man = out_man << 5;
                    out_exp = out_exp - 8'd5;
                end else if (out_man[17]) begin
                    out_man = out_man << 6;
                    out_exp = out_exp - 8'd6;
                end else if (out_man[16]) begin
                    out_man = out_man << 7;
                    out_exp = out_exp - 8'd7;
                end else if (out_man[15]) begin
                    out_man = out_man << 8;
                    out_exp = out_exp - 8'd8;
                end else if (out_man[14]) begin
                    out_man = out_man << 9;
                    out_exp = out_exp - 8'd9;
                end else if (out_man[13]) begin
                    out_man = out_man << 10;
                    out_exp = out_exp - 8'd10;
                end else if (out_man[12]) begin
                    out_man = out_man << 11;
                    out_exp = out_exp - 8'd11;
                end else if (out_man[11]) begin
                    out_man = out_man << 12;
                    out_exp = out_exp - 8'd12;
                end else if (out_man[10]) begin
                    out_man = out_man << 13;
                    out_exp = out_exp - 8'd13;
                end else if (out_man[9]) begin
                    out_man = out_man << 14;
                    out_exp = out_exp - 8'd14;
                end else if (out_man[8]) begin
                    out_man = out_man << 15;
                    out_exp = out_exp - 8'd15;
                end else if (out_man[7]) begin
                    out_man = out_man << 16;
                    out_exp = out_exp - 8'd16;
                end else if (out_man[6]) begin
                    out_man = out_man << 17;
                    out_exp = out_exp - 8'd17;
                end else if (out_man[5]) begin
                    out_man = out_man << 18;
                    out_exp = out_exp - 8'd18;
                end else if (out_man[4]) begin
                    out_man = out_man << 19;
                    out_exp = out_exp - 8'd19;
                end else if (out_man[3]) begin
                    out_man = out_man << 20;
                    out_exp = out_exp - 8'd20;
                end else if (out_man[2]) begin
                    out_man = out_man << 21;
                    out_exp = out_exp - 8'd21;
                end else if (out_man[1]) begin
                    out_man = out_man << 22;
                    out_exp = out_exp - 8'd22;
                end else if (out_man[0]) begin
                    out_man = out_man << 23;
                    out_exp = out_exp - 8'd23;
                end
            end
        end
    end
endmodule

module fp_adder_32bit (
    input  [31:0] a,
    input  [31:0] b,
    output reg [31:0] s
);

    reg        a_sign;
    reg [7:0]  a_exp;
    reg [22:0] a_frac;
    reg [23:0] a_man;

    reg        b_sign;
    reg [7:0]  b_exp;
    reg [22:0] b_frac;
    reg [23:0] b_man;

    reg        larger_sign;
    reg [7:0]  larger_exp;
    reg [23:0] larger_man;

    reg        smaller_sign;
    reg [7:0]  smaller_exp;
    reg [23:0] smaller_man;

    reg [7:0]  exp_diff;
    reg [23:0] aligned_small_man;

    reg        res_sign;
    reg [7:0]  res_exp_pre;
    reg [24:0] res_man_pre;

    wire [7:0]  norm_exp;
    wire [24:0] norm_man;

    fp_add_normalize u_norm (
        .in_exp (res_exp_pre),
        .in_man (res_man_pre),
        .out_exp(norm_exp),
        .out_man(norm_man)
    );

    always @(*) begin
        // Default output.
        s = 32'd0;

        // Unpack operands.
        a_sign = a[31];
        a_exp  = a[30:23];
        a_frac = a[22:0];
        a_man  = (a_exp == 8'd0) ? {1'b0, a_frac} : {1'b1, a_frac};

        b_sign = b[31];
        b_exp  = b[30:23];
        b_frac = b[22:0];
        b_man  = (b_exp == 8'd0) ? {1'b0, b_frac} : {1'b1, b_frac};

        // Default intermediate values.
        larger_sign      = 1'b0;
        larger_exp       = 8'd0;
        larger_man       = 24'd0;
        smaller_sign     = 1'b0;
        smaller_exp      = 8'd0;
        smaller_man      = 24'd0;
        exp_diff         = 8'd0;
        aligned_small_man = 24'd0;
        res_sign         = 1'b0;
        res_exp_pre      = 8'd0;
        res_man_pre      = 25'd0;

        // Special-case handling for NaN and Infinity.
        if ((a_exp == 8'hFF) && (a_frac != 23'd0)) begin
            // a is NaN
            s = {1'b0, 8'hFF, 23'h400000};
        end else if ((b_exp == 8'hFF) && (b_frac != 23'd0)) begin
            // b is NaN
            s = {1'b0, 8'hFF, 23'h400000};
        end else if ((a_exp == 8'hFF) && (b_exp == 8'hFF)) begin
            // inf + inf, or inf + (-inf)
            if (a_sign != b_sign)
                s = {1'b0, 8'hFF, 23'h400000}; // NaN
            else
                s = {a_sign, 8'hFF, 23'd0};    // Infinity
        end else if (a_exp == 8'hFF) begin
            s = {a_sign, 8'hFF, 23'd0};
        end else if (b_exp == 8'hFF) begin
            s = {b_sign, 8'hFF, 23'd0};
        end else if ((a_exp == 8'd0) && (a_frac == 23'd0)) begin
            // a is zero
            s = b;
        end else if ((b_exp == 8'd0) && (b_frac == 23'd0)) begin
            // b is zero
            s = a;
        end else begin
            // Select operand with larger magnitude.
            if ((a_exp > b_exp) || ((a_exp == b_exp) && (a_man >= b_man))) begin
                larger_sign  = a_sign;
                larger_exp   = (a_exp == 8'd0) ? 8'd1 : a_exp;
                larger_man   = a_man;
                smaller_sign = b_sign;
                smaller_exp  = (b_exp == 8'd0) ? 8'd1 : b_exp;
                smaller_man  = b_man;
            end else begin
                larger_sign  = b_sign;
                larger_exp   = (b_exp == 8'd0) ? 8'd1 : b_exp;
                larger_man   = b_man;
                smaller_sign = a_sign;
                smaller_exp  = (a_exp == 8'd0) ? 8'd1 : a_exp;
                smaller_man  = a_man;
            end

            // Align smaller mantissa.
            exp_diff = larger_exp - smaller_exp;
            if (exp_diff >= 8'd24)
                aligned_small_man = 24'd0;
            else
                aligned_small_man = smaller_man >> exp_diff;

            // Add or subtract mantissas.
            res_exp_pre = larger_exp;
            if (larger_sign == smaller_sign) begin
                res_man_pre = {1'b0, larger_man} + {1'b0, aligned_small_man};
                res_sign    = larger_sign;
            end else begin
                res_man_pre = {1'b0, larger_man} - {1'b0, aligned_small_man};
                res_sign    = larger_sign;
            end

            // Pack final result.
            if (res_man_pre == 25'd0) begin
                s = 32'd0;
            end else if (norm_exp >= 8'hFF) begin
                // Overflow to infinity.
                s = {res_sign, 8'hFF, 23'd0};
            end else if ((norm_exp == 8'd1) && (norm_man[23] == 1'b0)) begin
                // Subnormal result.
                s = {res_sign, 8'd0, norm_man[22:0]};
            end else begin
                // Normal result.
                s = {res_sign, norm_exp, norm_man[22:0]};
            end
        end
    end

endmodule