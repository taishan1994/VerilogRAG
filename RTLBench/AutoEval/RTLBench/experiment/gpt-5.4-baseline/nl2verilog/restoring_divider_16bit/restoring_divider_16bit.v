module restoring_divider_16bit (
    input  [15:0] a,  // Dividend
    input  [15:0] b,  // Divisor
    output reg [15:0] q,  // Quotient
    output reg [15:0] r   // Remainder
);

    integer i;
    reg [16:0] rem;
    reg [15:0] quot;

    always @* begin
        // Default values
        rem  = 17'd0;
        quot = 16'd0;
        q    = 16'd0;
        r    = 16'd0;

        // Division-by-zero handling:
        // quotient = 0, remainder = dividend
        if (b == 16'd0) begin
            q = 16'd0;
            r = a;
        end else begin
            // Unsigned restoring division
            for (i = 15; i >= 0; i = i - 1) begin
                // Shift left remainder and bring in next dividend bit
                rem = {rem[15:0], a[i]};

                // Subtract divisor if possible and set quotient bit
                if (rem >= {1'b0, b}) begin
                    rem     = rem - {1'b0, b};
                    quot[i] = 1'b1;
                end else begin
                    quot[i] = 1'b0;
                end
            end

            q = quot;
            r = rem[15:0];
        end
    end

endmodule