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

    // Internal registers for multi-cycle restoring division
    reg         busy;
    reg [4:0]   count;
    reg [15:0]  dividend_reg;
    reg [15:0]  divisor_reg;
    reg [15:0]  quotient_reg;
    reg [16:0]  remainder_reg;

    // One iteration of restoring division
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
            // Default: done is a one-cycle pulse
            done <= 1'b0;

            if (!busy) begin
                if (start) begin
                    // Handle divide-by-zero as a special case:
                    // quotient = 0, remainder = dividend, done pulses immediately.
                    if (b == 16'd0) begin
                        q    <= 16'd0;
                        r    <= a;
                        done <= 1'b1;
                        busy <= 1'b0;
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
                // Perform one division iteration per clock cycle
                dividend_reg  <= {dividend_reg[14:0], 1'b0};
                quotient_reg  <= next_quotient;
                remainder_reg <= next_remainder;

                if (count == 5'd15) begin
                    busy <= 1'b0;
                    q    <= next_quotient;
                    r    <= next_remainder[15:0];
                    done <= 1'b1;
                end else begin
                    count <= count + 5'd1;
                end
            end
        end
    end

endmodule