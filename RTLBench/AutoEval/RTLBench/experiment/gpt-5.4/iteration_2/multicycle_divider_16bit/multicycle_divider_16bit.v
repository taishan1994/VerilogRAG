module multicycle_divider_16bit (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg  [15:0] q,
    output reg  [15:0] r,
    output reg         done
);

    // Busy flag indicates an active multi-cycle division operation.
    reg        busy;

    // Iteration counter: 16 cycles are required for a 16-bit restoring divider.
    reg [4:0]  count;

    // Internal registers.
    reg [15:0] dividend_reg;
    reg [15:0] divisor_reg;
    reg [15:0] quotient_reg;
    reg [16:0] remainder_reg;

    // Temporary combinational values for one division step.
    reg [16:0] rem_shifted;
    reg [16:0] rem_subtracted;
    reg        quotient_bit;

    // Combinational one-iteration datapath.
    always @(*) begin
        // Shift remainder left and bring in the next dividend bit.
        rem_shifted = {remainder_reg[15:0], dividend_reg[15]};

        // Compare/subtract against zero-extended divisor.
        if (rem_shifted >= {1'b0, divisor_reg}) begin
            rem_subtracted = rem_shifted - {1'b0, divisor_reg};
            quotient_bit   = 1'b1;
        end else begin
            rem_subtracted = rem_shifted;
            quotient_bit   = 1'b0;
        end
    end

    // Sequential control and register update.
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
            // Default: done is a one-clock pulse.
            done <= 1'b0;

            if (!busy) begin
                // Accept a new request only when idle.
                if (start) begin
                    // Divide-by-zero handling:
                    // return quotient = 0, remainder = dividend, done = 1 for one cycle.
                    if (b == 16'd0) begin
                        q            <= 16'd0;
                        r            <= a;
                        done         <= 1'b1;
                        busy         <= 1'b0;
                        count        <= 5'd0;
                        dividend_reg <= 16'd0;
                        divisor_reg  <= 16'd0;
                        quotient_reg <= 16'd0;
                        remainder_reg<= 17'd0;
                    end else begin
                        busy         <= 1'b1;
                        count        <= 5'd0;
                        dividend_reg <= a;
                        divisor_reg  <= b;
                        quotient_reg <= 16'd0;
                        remainder_reg<= 17'd0;
                    end
                end
            end else begin
                // Perform one restoring-division iteration per clock.
                remainder_reg <= rem_subtracted;
                quotient_reg  <= {quotient_reg[14:0], quotient_bit};
                dividend_reg  <= {dividend_reg[14:0], 1'b0};

                if (count == 5'd15) begin
                    // Final iteration completed: publish result and return to idle.
                    busy  <= 1'b0;
                    count <= 5'd0;
                    q     <= {quotient_reg[14:0], quotient_bit};
                    r     <= rem_subtracted[15:0];
                    done  <= 1'b1;
                end else begin
                    count <= count + 5'd1;
                end
            end
        end
    end

endmodule