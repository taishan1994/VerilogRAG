module multicycle_divider_16bit (
    input              clk,
    input              rst,
    input              start,
    input      [15:0]  a,
    input      [15:0]  b,
    output reg [15:0]  q,
    output reg [15:0]  r,
    output reg         done
);

    // Internal registers for multi-cycle unsigned division
    reg [15:0] divisor_reg;
    reg [15:0] dividend_reg;
    reg [15:0] quotient_reg;
    reg [16:0] remainder_reg;
    reg [4:0]  count;
    reg        busy;

    // Temporary registers used during each division step
    reg [16:0] rem_shifted;
    reg [16:0] rem_next;
    reg        qbit;
    reg [15:0] quotient_next;

    // 16-cycle restoring divider
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q            <= 16'd0;
            r            <= 16'd0;
            done         <= 1'b0;
            divisor_reg  <= 16'd0;
            dividend_reg <= 16'd0;
            quotient_reg <= 16'd0;
            remainder_reg<= 17'd0;
            count        <= 5'd0;
            busy         <= 1'b0;
            rem_shifted  <= 17'd0;
            rem_next     <= 17'd0;
            qbit         <= 1'b0;
            quotient_next<= 16'd0;
        end else begin
            // Default: done is a one-cycle pulse
            done <= 1'b0;

            // Start a new division only when not busy
            if (start && !busy) begin
                // Handle divide-by-zero as a special case
                if (b == 16'd0) begin
                    q    <= 16'd0;
                    r    <= a;
                    done <= 1'b1;
                    busy <= 1'b0;
                end else begin
                    divisor_reg   <= b;
                    dividend_reg  <= a;
                    quotient_reg  <= 16'd0;
                    remainder_reg <= 17'd0;
                    count         <= 5'd16;
                    busy          <= 1'b1;
                end
            end else if (busy) begin
                // One restoring division iteration per clock cycle
                rem_shifted = {remainder_reg[15:0], dividend_reg[15]};

                if (rem_shifted >= {1'b0, divisor_reg}) begin
                    rem_next = rem_shifted - {1'b0, divisor_reg};
                    qbit     = 1'b1;
                end else begin
                    rem_next = rem_shifted;
                    qbit     = 1'b0;
                end

                quotient_next = {quotient_reg[14:0], qbit};

                remainder_reg <= rem_next;
                quotient_reg  <= quotient_next;
                dividend_reg  <= {dividend_reg[14:0], 1'b0};
                count         <= count - 5'd1;

                // Finish after 16 iterations
                if (count == 5'd1) begin
                    q    <= quotient_next;
                    r    <= rem_next[15:0];
                    done <= 1'b1;
                    busy <= 1'b0;
                end
            end
        end
    end

endmodule