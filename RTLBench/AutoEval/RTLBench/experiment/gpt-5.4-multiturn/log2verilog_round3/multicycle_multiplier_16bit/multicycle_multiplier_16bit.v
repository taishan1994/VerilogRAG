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
    reg [31:0] multiplicand_reg;
    reg [15:0] multiplier_reg;
    reg [4:0]  count;
    reg        busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            multiplicand_reg <= 32'd0;
            multiplier_reg   <= 16'd0;
            p                <= 32'd0;
            count            <= 5'd0;
            busy             <= 1'b0;
            done             <= 1'b0;
        end else begin
            // Default: done is a one-cycle pulse when multiplication completes
            done <= 1'b0;

            if (start && !busy) begin
                // Load operands and initialize multiplication
                multiplicand_reg <= {16'd0, a};
                multiplier_reg   <= b;
                p                <= 32'd0;
                count            <= 5'd16;
                busy             <= 1'b1;
            end else if (busy) begin
                // Add multiplicand to partial product if current multiplier bit is 1
                if (multiplier_reg[0]) begin
                    p <= p + multiplicand_reg;
                end

                // Shift registers for next cycle
                multiplicand_reg <= multiplicand_reg << 1;
                multiplier_reg   <= multiplier_reg >> 1;
                count            <= count - 1'b1;

                // Finish after 16 iterations
                if (count == 5'd1) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                end
            end
        end
    end

endmodule