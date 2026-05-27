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

    // Internal control
    reg        busy;
    reg [4:0]  count;          // 0 to 15 for 16 iterations

    // Internal datapath registers
    reg [15:0] dividend_reg;   // Shift register holding remaining dividend bits
    reg [15:0] divisor_reg;    // Latched divisor
    reg [16:0] remainder_reg;  // 17-bit remainder to avoid overflow during shift/subtract
    reg [15:0] quotient_reg;   // Quotient being built MSB-first

    // One-step combinational datapath
    wire [16:0] remainder_shifted;
    wire        subtract_en;
    wire [16:0] remainder_next;
    wire [15:0] quotient_next;

    // Shift in the next dividend bit to the remainder
    assign remainder_shifted = {remainder_reg[15:0], dividend_reg[15]};

    // Compare shifted remainder against divisor (zero-extended to 17 bits)
    assign subtract_en = (remainder_shifted >= {1'b0, divisor_reg});

    // Optional subtraction
    assign remainder_next = subtract_en ? (remainder_shifted - {1'b0, divisor_reg})
                                        :  remainder_shifted;

    // Build quotient one bit per cycle, MSB first
    assign quotient_next = {quotient_reg[14:0], subtract_en};

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy          <= 1'b0;
            count         <= 5'd0;
            dividend_reg  <= 16'd0;
            divisor_reg   <= 16'd0;
            remainder_reg <= 17'd0;
            quotient_reg  <= 16'd0;
            q             <= 16'd0;
            r             <= 16'd0;
            done          <= 1'b0;
        end else begin
            // Default: done is a one-cycle pulse
            done <= 1'b0;

            // Accept a new request only when idle
            if (!busy) begin
                if (start) begin
                    // Divide-by-zero handling:
                    // quotient = 0, remainder = dividend, done pulses immediately
                    if (b == 16'd0) begin
                        q             <= 16'd0;
                        r             <= a;
                        done          <= 1'b1;
                        busy          <= 1'b0;
                        count         <= 5'd0;
                        dividend_reg  <= 16'd0;
                        divisor_reg   <= 16'd0;
                        remainder_reg <= 17'd0;
                        quotient_reg  <= 16'd0;
                    end else begin
                        busy          <= 1'b1;
                        count         <= 5'd0;
                        dividend_reg  <= a;
                        divisor_reg   <= b;
                        remainder_reg <= 17'd0;
                        quotient_reg  <= 16'd0;
                    end
                end
            end else begin
                // Perform one unsigned restoring division iteration per clock
                dividend_reg  <= {dividend_reg[14:0], 1'b0};
                remainder_reg <= remainder_next;
                quotient_reg  <= quotient_next;

                // After the 16th iteration, publish the result
                if (count == 5'd15) begin
                    busy <= 1'b0;
                    q    <= quotient_next;
                    r    <= remainder_next[15:0];
                    done <= 1'b1;
                    count <= 5'd0;
                end else begin
                    count <= count + 5'd1;
                end
            end
        end
    end

endmodule