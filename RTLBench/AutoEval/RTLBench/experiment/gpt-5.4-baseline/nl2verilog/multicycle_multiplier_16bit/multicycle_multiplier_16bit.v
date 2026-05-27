module multicycle_multiplier_16bit (
    input              clk,
    input              rst,
    input              start,
    input      [15:0]  a,
    input      [15:0]  b,
    output reg [31:0]  p,
    output reg         done
);

    // Internal registers for iterative shift-and-add multiplication
    reg [31:0] multiplicand_reg;
    reg [15:0] multiplier_reg;
    reg [31:0] accumulator_reg;
    reg [4:0]  count_reg;
    reg        busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            multiplicand_reg <= 32'd0;
            multiplier_reg   <= 16'd0;
            accumulator_reg  <= 32'd0;
            count_reg        <= 5'd0;
            busy             <= 1'b0;
            p                <= 32'd0;
            done             <= 1'b0;
        end else begin
            // Default: deassert done unless finishing an operation
            done <= 1'b0;

            if (start && !busy) begin
                // Latch inputs and start a new multiply operation
                multiplicand_reg <= {16'd0, a};
                multiplier_reg   <= b;
                accumulator_reg  <= 32'd0;
                count_reg        <= 5'd0;
                busy             <= 1'b1;
            end else if (busy) begin
                // Perform one bit of unsigned shift-and-add multiplication per cycle
                if (count_reg == 5'd15) begin
                    // Final iteration: compute and publish the product
                    if (multiplier_reg[0]) begin
                        p <= accumulator_reg + multiplicand_reg;
                    end else begin
                        p <= accumulator_reg;
                    end

                    busy            <= 1'b0;
                    done            <= 1'b1;
                    accumulator_reg <= accumulator_reg;
                    multiplicand_reg <= multiplicand_reg;
                    multiplier_reg  <= multiplier_reg;
                    count_reg       <= count_reg;
                end else begin
                    if (multiplier_reg[0]) begin
                        accumulator_reg <= accumulator_reg + multiplicand_reg;
                    end

                    multiplicand_reg <= multiplicand_reg << 1;
                    multiplier_reg   <= multiplier_reg >> 1;
                    count_reg        <= count_reg + 5'd1;
                end
            end
        end
    end

endmodule