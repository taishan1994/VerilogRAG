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

    // Internal registers
    reg        busy;
    reg [4:0]  count;          // Counts 16 division iterations: 0 to 15
    reg [15:0] divisor_reg;
    reg [15:0] dividend_reg;
    reg [15:0] remainder_reg;
    reg [15:0] quotient_reg;

    // Combinational signals for one division step
    wire [15:0] remainder_shifted;
    wire        subtract_en;
    wire [15:0] remainder_next;
    wire [15:0] quotient_next;

    // Shift next dividend bit into the remainder
    assign remainder_shifted = {remainder_reg[14:0], dividend_reg[15]};

    // Compare shifted remainder against divisor
    assign subtract_en      = (remainder_shifted >= divisor_reg);

    // Next remainder after optional subtraction
    assign remainder_next   = subtract_en ? (remainder_shifted - divisor_reg)
                                          :  remainder_shifted;

    // Build quotient one bit per cycle, MSB first
    assign quotient_next    = {quotient_reg[14:0], subtract_en};

    // Sequential control and datapath
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy         <= 1'b0;
            count        <= 5'd0;
            divisor_reg  <= 16'd0;
            dividend_reg <= 16'd0;
            remainder_reg<= 16'd0;
            quotient_reg <= 16'd0;
            q            <= 16'd0;
            r            <= 16'd0;
            done         <= 1'b0;
        end else begin
            // Default: done is a one-cycle pulse when operation completes
            done <= 1'b0;

            // Start a new division only when not busy
            if (start && !busy) begin
                // Handle divide-by-zero gracefully:
                // return q = 0, r = a, and assert done.
                if (b == 16'd0) begin
                    q            <= 16'd0;
                    r            <= a;
                    done         <= 1'b1;
                    busy         <= 1'b0;
                    count        <= 5'd0;
                    divisor_reg  <= 16'd0;
                    dividend_reg <= 16'd0;
                    remainder_reg<= 16'd0;
                    quotient_reg <= 16'd0;
                end else begin
                    busy         <= 1'b1;
                    count        <= 5'd0;
                    divisor_reg  <= b;
                    dividend_reg <= a;
                    remainder_reg<= 16'd0;
                    quotient_reg <= 16'd0;
                end
            end else if (busy) begin
                // Perform one restoring division iteration per clock
                dividend_reg  <= {dividend_reg[14:0], 1'b0};
                remainder_reg <= remainder_next;
                quotient_reg  <= quotient_next;

                // After 16 iterations, publish result
                if (count == 5'd15) begin
                    busy <= 1'b0;
                    q    <= quotient_next;
                    r    <= remainder_next;
                    done <= 1'b1;
                end

                count <= count + 5'd1;
            end
        end
    end

endmodule