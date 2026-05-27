module multicycle_multiplier_16bit (
    input              clk,
    input              rst,
    input              start,
    input      [15:0]  a,
    input      [15:0]  b,
    output reg [31:0]  p,
    output reg         done
);

    // Internal registers for shift-and-add multiplication
    reg        busy;
    reg [4:0]  count;
    reg [31:0] multiplicand_reg;
    reg [15:0] multiplier_reg;
    reg [31:0] product_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy            <= 1'b0;
            count           <= 5'd0;
            multiplicand_reg <= 32'd0;
            multiplier_reg  <= 16'd0;
            product_reg     <= 32'd0;
            p               <= 32'd0;
            done            <= 1'b0;
        end else begin
            // Default: done is a one-cycle pulse when multiplication completes
            done <= 1'b0;

            // Start a new multiplication only when the unit is idle
            if (start && !busy) begin
                busy             <= 1'b1;
                count            <= 5'd0;
                multiplicand_reg <= {16'd0, a};
                multiplier_reg   <= b;
                product_reg      <= 32'd0;
            end
            else if (busy) begin
                // Last iteration: generate final result and completion pulse
                if (count == 5'd15) begin
                    if (multiplier_reg[0])
                        p <= product_reg + multiplicand_reg;
                    else
                        p <= product_reg;

                    busy <= 1'b0;
                    done <= 1'b1;
                end
                else begin
                    // Accumulate partial product when current multiplier bit is 1
                    if (multiplier_reg[0])
                        product_reg <= product_reg + multiplicand_reg;

                    // Prepare for next bit
                    multiplicand_reg <= multiplicand_reg << 1;
                    multiplier_reg   <= multiplier_reg >> 1;
                    count            <= count + 1'b1;
                end
            end
        end
    end

endmodule