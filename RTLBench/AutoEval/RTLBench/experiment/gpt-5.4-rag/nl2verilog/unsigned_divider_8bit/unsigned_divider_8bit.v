module unsigned_divider_8bit (
    input  [7:0] a, // dividend
    input  [7:0] b, // divisor
    output [7:0] q, // quotient
    output [7:0] r  // remainder
);

    reg [7:0] q_reg;
    reg [7:0] r_reg;
    reg [8:0] rem_ext;
    integer i;

    always @(*) begin
        // Default values
        q_reg   = 8'b0;
        r_reg   = 8'b0;
        rem_ext = 9'b0;

        // Divide-by-zero protection
        if (b == 8'b0) begin
            q_reg = 8'b0;
            r_reg = a;
        end else begin
            // Restoring division algorithm
            for (i = 7; i >= 0; i = i - 1) begin
                rem_ext = {rem_ext[7:0], a[i]};
                if (rem_ext >= {1'b0, b}) begin
                    rem_ext = rem_ext - {1'b0, b};
                    q_reg[i] = 1'b1;
                end else begin
                    q_reg[i] = 1'b0;
                end
            end
            r_reg = rem_ext[7:0];
        end
    end

    assign q = q_reg;
    assign r = r_reg;

endmodule