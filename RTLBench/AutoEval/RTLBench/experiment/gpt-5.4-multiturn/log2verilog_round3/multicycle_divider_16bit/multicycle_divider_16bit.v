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

    // -------------------------------------------------------------------------
    // 16-bit unsigned multi-cycle divider
    // Algorithm: restoring division, one bit per clock, 16 cycles total
    //
    // Handshake behavior:
    // - Assert start in IDLE to begin a divide operation.
    // - done is asserted in DONE state and remains high until start is deasserted.
    //   This avoids missing a one-cycle pulse in simulation/test environments.
    // -------------------------------------------------------------------------

    localparam [1:0]
        STATE_IDLE = 2'd0,
        STATE_RUN  = 2'd1,
        STATE_DONE = 2'd2;

    reg [1:0]  state;
    reg [4:0]  iter;

    // Internal working registers
    reg [15:0] dividend_reg;
    reg [15:0] divisor_reg;
    reg [15:0] quotient_reg;
    reg [16:0] remainder_reg;

    // Combinational signals for one restoring-division step
    reg [16:0] rem_shifted;
    reg [16:0] rem_after_sub;
    reg [15:0] quo_next;
    reg [16:0] rem_next;
    reg        quo_bit;

    // One division iteration
    always @(*) begin
        // Shift remainder left and bring in next dividend bit (MSB first)
        rem_shifted = {remainder_reg[15:0], dividend_reg[15]};

        // Default: subtraction not performed
        rem_after_sub = rem_shifted;
        quo_bit       = 1'b0;

        // If remainder is large enough, subtract divisor and set quotient bit
        if (rem_shifted >= {1'b0, divisor_reg}) begin
            rem_after_sub = rem_shifted - {1'b0, divisor_reg};
            quo_bit       = 1'b1;
        end

        // Shift quotient left and append newly generated quotient bit
        quo_next = {quotient_reg[14:0], quo_bit};
        rem_next = rem_after_sub;
    end

    // Sequential control and datapath update
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state         <= STATE_IDLE;
            iter          <= 5'd0;
            dividend_reg  <= 16'd0;
            divisor_reg   <= 16'd0;
            quotient_reg  <= 16'd0;
            remainder_reg <= 17'd0;
            q             <= 16'd0;
            r             <= 16'd0;
            done          <= 1'b0;
        end else begin
            case (state)
                STATE_IDLE: begin
                    done <= 1'b0;

                    if (start) begin
                        // Handle divide-by-zero immediately
                        if (b == 16'd0) begin
                            q     <= 16'd0;
                            r     <= a;
                            done  <= 1'b1;
                            state <= STATE_DONE;
                        end else begin
                            // Initialize division
                            dividend_reg  <= a;
                            divisor_reg   <= b;
                            quotient_reg  <= 16'd0;
                            remainder_reg <= 17'd0;
                            iter          <= 5'd0;
                            state         <= STATE_RUN;
                        end
                    end
                end

                STATE_RUN: begin
                    // Perform one restoring-division iteration per clock
                    dividend_reg  <= {dividend_reg[14:0], 1'b0};
                    quotient_reg  <= quo_next;
                    remainder_reg <= rem_next;

                    if (iter == 5'd15) begin
                        // Final iteration completed
                        q     <= quo_next;
                        r     <= rem_next[15:0];
                        done  <= 1'b1;
                        state <= STATE_DONE;
                    end else begin
                        iter <= iter + 5'd1;
                    end
                end

                STATE_DONE: begin
                    // Hold completion high until start is released
                    done <= 1'b1;

                    if (!start) begin
                        done  <= 1'b0;
                        state <= STATE_IDLE;
                    end
                end

                default: begin
                    state         <= STATE_IDLE;
                    iter          <= 5'd0;
                    dividend_reg  <= 16'd0;
                    divisor_reg   <= 16'd0;
                    quotient_reg  <= 16'd0;
                    remainder_reg <= 17'd0;
                    q             <= 16'd0;
                    r             <= 16'd0;
                    done          <= 1'b0;
                end
            endcase
        end
    end

endmodule