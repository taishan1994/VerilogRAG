module unsigned_divider_8bit (
    input  [7:0] a,  // dividend
    input  [7:0] b,  // divisor
    output reg [7:0] q,  // quotient
    output reg [7:0] r   // remainder
);

    integer i;
    reg [8:0] rem;
    reg [7:0] quot;

    always @* begin
        // Default values
        rem  = 9'd0;
        quot = 8'd0;
        q    = 8'd0;
        r    = 8'd0;

        // Handle divide-by-zero safely
        if (b == 8'd0) begin
            q = 8'd0;
            r = a;
        end else begin
            // Restoring division algorithm
            for (i = 7; i >= 0; i = i - 1) begin
                rem = {rem[7:0], a[i]};
                if (rem >= {1'b0, b}) begin
                    rem     = rem - {1'b0, b};
                    quot[i] = 1'b1;
                end else begin
                    quot[i] = 1'b0;
                end
            end

            q = quot;
            r = rem[7:0];
        end
    end

endmodule