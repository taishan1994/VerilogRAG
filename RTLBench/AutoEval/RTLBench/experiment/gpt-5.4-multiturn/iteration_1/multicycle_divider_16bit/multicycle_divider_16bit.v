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

    // Internal control/state
    reg        busy;
    reg [4:0]  count;

    // Working registers
    reg [15:0] dividend_reg;
    reg [15:0] divisor_reg;
    reg [15:0] quotient_reg;
    reg [16:0] remainder_reg;

    // Combinational values for one restoring-division iteration
    reg [16:0] rem_shifted;
    reg [16:0] rem_next;
    reg [15:0] quot_next;
    reg        qbit_next;

    always @(*) begin
        // Shift in the next dividend bit into the remainder
        rem_shifted = {remainder_reg[15:0], dividend_reg[15]};

        // Compare/subtract divisor and generate the next quotient bit
        if (rem_shifted >= {1'b0, divisor_reg}) begin
            rem_next  = rem_shifted - {1'b0, divisor_reg};
            qbit_next = 1'b1;
        end else begin
            rem_next  = rem_shifted;
            qbit_next = 1'b0;
        end

        // Shift quotient left and insert the newly generated bit
        quot_next = {quotient_reg[14:0], qbit_next};
    end

    // Sequential control/data path
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy         <= 1'b0;
            count        <= 5'd0;
            dividend_reg <= 16'd0;
            divisor_reg  <= 16'd0;
            quotient_reg <= 16'd0;
            remainder_reg<= 17'd0;
            q            <= 16'd0;
            r            <= 16'd0;
            done         <= 1'b0;
        end else begin
            // done is a one-clock completion pulse
            done <= 1'b0;

            if (!busy) begin
                if (start) begin
                    // Divide-by-zero handling:
                    // return quotient = 0, remainder = dividend, done = 1 for one cycle
                    if (b == 16'd0) begin
                        q    <= 16'd0;
                        r    <= a;
                        done <= 1'b1;
                        busy <= 1'b0;
                    end else begin
                        busy         <= 1'b1;
                        count        <= 5'd16;   // 16 iterations required
                        dividend_reg <= a;
                        divisor_reg  <= b;
                        quotient_reg <= 16'd0;
                        remainder_reg<= 17'd0;
                    end
                end
            end else begin
                // Execute one restoring-division iteration per clock
                dividend_reg  <= {dividend_reg[14:0], 1'b0};
                quotient_reg  <= quot_next;
                remainder_reg <= rem_next;
                count         <= count - 5'd1;

                // After the 16th iteration, publish the result and finish
                if (count == 5'd1) begin
                    busy <= 1'b0;
                    q    <= quot_next;
                    r    <= rem_next[15:0];
                    done <= 1'b1;
                end
            end
        end
    end

endmodule