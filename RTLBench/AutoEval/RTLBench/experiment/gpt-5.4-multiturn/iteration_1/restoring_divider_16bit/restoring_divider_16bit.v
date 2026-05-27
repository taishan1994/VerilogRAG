module restoring_divider_16bit (
    input  [15:0] a,
    input  [15:0] b,
    output reg [15:0] q,
    output reg [15:0] r
);

    integer i;
    reg [16:0] rem;
    reg [16:0] divisor_ext;
    reg [15:0] quotient;

    always @* begin
        // Default values
        q = 16'b0;
        r = 16'b0;
        rem = 17'b0;
        quotient = 16'b0;
        divisor_ext = {1'b0, b};

        // Handle divide-by-zero case
        if (b == 16'b0) begin
            q = 16'b0;
            r = a;
        end else begin
            // Unsigned restoring division
            rem = 17'b0;
            quotient = 16'b0;

            for (i = 15; i >= 0; i = i - 1) begin
                // Shift left remainder and bring in next dividend bit
                rem = {rem[15:0], a[i]};

                // Subtract divisor if remainder is large enough
                if (rem >= divisor_ext) begin
                    rem = rem - divisor_ext;
                    quotient[i] = 1'b1;
                end else begin
                    quotient[i] = 1'b0;
                end
            end

            q = quotient;
            r = rem[15:0];
        end
    end

endmodule