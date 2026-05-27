module multicycle_divider_16bit (
    input             clk,
    input             rst,
    input             start,
    input      [15:0] a,
    input      [15:0] b,
    output reg [15:0] q,
    output reg [15:0] r,
    output reg        done
);

    // Internal registers for iterative unsigned division
    reg        busy;
    reg [15:0] divisor_reg;
    reg [15:0] dividend_reg;
    reg [15:0] quotient_reg;
    reg [16:0] remainder_reg;   // 17 bits to hold compare/subtract intermediate
    reg [4:0]  count;           // Counts 16 division iterations

    // One division iteration:
    // Shift next dividend bit into remainder, compare with divisor,
    // subtract when possible, and shift quotient bit in.
    wire [16:0] shifted_remainder;
    wire        subtract_en;
    wire [16:0] next_remainder;
    wire [15:0] next_quotient;

    assign shifted_remainder = {remainder_reg[15:0], dividend_reg[15]};
    assign subtract_en       = (shifted_remainder >= {1'b0, divisor_reg});
    assign next_remainder    = subtract_en ? (shifted_remainder - {1'b0, divisor_reg})
                                           : shifted_remainder;
    assign next_quotient     = {quotient_reg[14:0], subtract_en};

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q            <= 16'd0;
            r            <= 16'd0;
            done         <= 1'b0;
            busy         <= 1'b0;
            divisor_reg  <= 16'd0;
            dividend_reg <= 16'd0;
            quotient_reg <= 16'd0;
            remainder_reg<= 17'd0;
            count        <= 5'd0;
        end else begin
            // Default: done is a completion pulse, deassert unless set below
            done <= 1'b0;

            // Start a new division only when not busy
            if (start && !busy) begin
                // Handle divide-by-zero deterministically
                if (b == 16'd0) begin
                    q    <= 16'd0;
                    r    <= a;
                    done <= 1'b1;
                    busy <= 1'b0;
                end else begin
                    busy         <= 1'b1;
                    divisor_reg  <= b;
                    dividend_reg <= a;
                    quotient_reg <= 16'd0;
                    remainder_reg<= 17'd0;
                    count        <= 5'd16;
                end
            end else if (busy) begin
                // Perform one bit of restoring division per clock
                dividend_reg <= {dividend_reg[14:0], 1'b0};
                quotient_reg <= next_quotient;
                remainder_reg<= next_remainder;
                count        <= count - 5'd1;

                // Final iteration completes the operation
                if (count == 5'd1) begin
                    busy <= 1'b0;
                    q    <= next_quotient;
                    r    <= next_remainder[15:0];
                    done <= 1'b1;
                end
            end
        end
    end

endmodule