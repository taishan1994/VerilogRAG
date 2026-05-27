module restoring_divider_16bit (
    input  [15:0] a, // dividend
    input  [15:0] b, // divisor
    output reg [15:0] q, // quotient
    output reg [15:0] r  // remainder
);

    reg [31:0] dividend_shift;
    reg [15:0] divisor_reg;
    reg [16:0] temp;
    integer i;

    always @(*) begin
        // Default assignments
        dividend_shift = {16'b0, a};
        divisor_reg    = b;
        q              = 16'b0;
        r              = 16'b0;

        // Unsigned restoring division
        if (b != 16'b0) begin
            for (i = 0; i < 16; i = i + 1) begin
                // Shift left partial remainder and quotient path
                dividend_shift = dividend_shift << 1;
                q              = q << 1;

                // Try subtracting divisor from upper 16 bits
                temp = {1'b0, dividend_shift[31:16]} - {1'b0, divisor_reg};

                // If subtraction is non-negative, keep result and set quotient bit
                if (temp[16] == 1'b0) begin
                    q[0] = 1'b1;
                    dividend_shift[31:16] = temp[15:0];
                end
            end

            r = dividend_shift[31:16];
        end
        else begin
            // Divide-by-zero handling
            q = 16'b0;
            r = a;
        end
    end

endmodule