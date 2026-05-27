module restoring_divider_16bit (
    input  [15:0] a,  // Dividend
    input  [15:0] b,  // Divisor
    output [15:0] q,  // Quotient
    output [15:0] r   // Remainder
);

    reg [15:0] q_reg;
    reg [15:0] r_reg;

    reg [31:0] dividend_shift;
    reg [16:0] temp;
    integer i;

    always @(*) begin
        // Default assignments
        q_reg = 16'b0;
        r_reg = 16'b0;
        dividend_shift = {16'b0, a};

        // Handle divide-by-zero condition
        if (b == 16'b0) begin
            q_reg = 16'b0;
            r_reg = a;
        end else begin
            // Unsigned restoring division algorithm
            for (i = 0; i < 16; i = i + 1) begin
                dividend_shift = dividend_shift << 1;
                q_reg = q_reg << 1;

                temp = {1'b0, dividend_shift[31:16]} - {1'b0, b};

                if (temp[16] == 1'b0) begin
                    q_reg[0] = 1'b1;
                    dividend_shift[31:16] = temp[15:0];
                end
            end

            r_reg = dividend_shift[31:16];
        end
    end

    assign q = q_reg;
    assign r = r_reg;

endmodule