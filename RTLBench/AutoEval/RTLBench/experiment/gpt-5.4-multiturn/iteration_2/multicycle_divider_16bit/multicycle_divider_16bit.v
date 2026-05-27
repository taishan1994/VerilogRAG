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

    // busy: divider is processing an operation
    // iter: counts completed division iterations (0 to 15)
    reg        busy;
    reg [4:0]  iter;

    // Internal working registers
    reg [15:0] dividend_reg;
    reg [15:0] divisor_reg;
    reg [15:0] quotient_reg;
    reg [16:0] remainder_reg;

    // Temporary variables for one restoring-division step
    reg [16:0] remainder_shifted;
    reg [16:0] remainder_subtracted;
    reg [15:0] quotient_next;
    reg [16:0] remainder_next;
    reg        quotient_bit;

    // One iteration of unsigned restoring division
    always @(*) begin
        // Shift left remainder and bring in the current MSB of dividend
        remainder_shifted = {remainder_reg[15:0], dividend_reg[15]};

        // Default values
        remainder_subtracted = remainder_shifted;
        quotient_bit         = 1'b0;

        // Subtract divisor if possible
        if (remainder_shifted >= {1'b0, divisor_reg}) begin
            remainder_subtracted = remainder_shifted - {1'b0, divisor_reg};
            quotient_bit         = 1'b1;
        end

        // Shift quotient left and insert the newly generated bit
        quotient_next  = {quotient_reg[14:0], quotient_bit};
        remainder_next = remainder_subtracted;
    end

    // Sequential logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy          <= 1'b0;
            iter          <= 5'd0;
            dividend_reg  <= 16'd0;
            divisor_reg   <= 16'd0;
            quotient_reg  <= 16'd0;
            remainder_reg <= 17'd0;
            q             <= 16'd0;
            r             <= 16'd0;
            done          <= 1'b0;
        end else begin
            // done is a one-clock pulse
            done <= 1'b0;

            if (!busy) begin
                if (start) begin
                    // Divide-by-zero handling:
                    // quotient = 0, remainder = dividend, done pulses high
                    if (b == 16'd0) begin
                        q    <= 16'd0;
                        r    <= a;
                        done <= 1'b1;
                        busy <= 1'b0;
                        iter <= 5'd0;
                    end else begin
                        busy          <= 1'b1;
                        iter          <= 5'd0;
                        dividend_reg  <= a;
                        divisor_reg   <= b;
                        quotient_reg  <= 16'd0;
                        remainder_reg <= 17'd0;
                    end
                end
            end else begin
                // Perform one division iteration per cycle
                dividend_reg  <= {dividend_reg[14:0], 1'b0};
                quotient_reg  <= quotient_next;
                remainder_reg <= remainder_next;

                if (iter == 5'd15) begin
                    // Final iteration completed
                    busy <= 1'b0;
                    q    <= quotient_next;
                    r    <= remainder_next[15:0];
                    done <= 1'b1;
                    iter <= 5'd0;
                end else begin
                    iter <= iter + 5'd1;
                end
            end
        end
    end

endmodule