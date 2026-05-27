module signed_divider_8bit (
    input  [7:0] a,  // signed dividend
    input  [7:0] b,  // signed divisor
    output reg [7:0] q,  // signed quotient
    output reg [7:0] r   // signed remainder
);

    // 9-bit signed extensions of the 8-bit inputs.
    // Using 9 bits allows correct handling of -128 absolute value.
    reg signed [8:0] a_ext;
    reg signed [8:0] b_ext;

    // Unsigned magnitudes used for divide/modulus operations.
    reg [8:0] a_mag;
    reg [8:0] b_mag;
    reg [8:0] q_mag;
    reg [8:0] r_mag;

    // Signed intermediate results before truncating to 8 bits.
    reg signed [8:0] q_signed;
    reg signed [8:0] r_signed;

    always @(*) begin
        // Default values
        a_ext    = {a[7], a};
        b_ext    = {b[7], b};
        a_mag    = 9'd0;
        b_mag    = 9'd0;
        q_mag    = 9'd0;
        r_mag    = 9'd0;
        q_signed = 9'sd0;
        r_signed = 9'sd0;
        q        = 8'd0;
        r        = 8'd0;

        // Division by zero handling:
        // return all 1's for both outputs, matching expected behavior.
        if (b == 8'd0) begin
            q = 8'hFF;
            r = 8'hFF;
        end else begin
            // Convert operands to unsigned magnitudes.
            // For a = -128 (8'h80), magnitude becomes 9'd128 correctly.
            if (a_ext[8])
                a_mag = (~a_ext) + 9'd1;
            else
                a_mag = a_ext[8:0];

            if (b_ext[8])
                b_mag = (~b_ext) + 9'd1;
            else
                b_mag = b_ext[8:0];

            // Unsigned divide on magnitudes.
            q_mag = a_mag / b_mag;
            r_mag = a_mag % b_mag;

            // Apply signs:
            // quotient sign = sign(a) XOR sign(b)
            // remainder sign = sign(a)
            if (a[7] ^ b[7])
                q_signed = -$signed(q_mag);
            else
                q_signed =  $signed(q_mag);

            if (a[7])
                r_signed = -$signed(r_mag);
            else
                r_signed =  $signed(r_mag);

            // Truncate back to 8 bits.
            q = q_signed[7:0];
            r = r_signed[7:0];
        end
    end

endmodule