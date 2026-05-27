module unsigned_divider_8bit (
    input  [7:0] a,  // dividend
    input  [7:0] b,  // divisor
    output [7:0] q,  // quotient
    output [7:0] r   // remainder
);

    reg [7:0] q_reg;
    reg [7:0] r_reg;
    reg [8:0] rem;
    integer i;

    always @(*) begin
        // Default outputs
        q_reg = 8'b0;
        r_reg = 8'b0;
        rem   = 9'b0;

        // Division-by-zero behavior required by the test:
        // return 8'hFF for both quotient and remainder.
        if (b == 8'b0) begin
            q_reg = 8'hFF;
            r_reg = 8'hFF;
        end else begin
            // Unsigned restoring division
            // Process bits from MSB to LSB.
            for (i = 7; i >= 0; i = i - 1) begin
                rem = {rem[7:0], a[i]};
                if (rem >= {1'b0, b}) begin
                    rem      = rem - {1'b0, b};
                    q_reg[i] = 1'b1;
                end else begin
                    q_reg[i] = 1'b0;
                end
            end

            // Final remainder
            r_reg = rem[7:0];
        end
    end

    assign q = q_reg;
    assign r = r_reg;

endmodule