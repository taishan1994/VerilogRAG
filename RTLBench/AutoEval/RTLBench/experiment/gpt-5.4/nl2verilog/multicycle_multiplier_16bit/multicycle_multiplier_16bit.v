module multicycle_multiplier_16bit (
    input              clk,
    input              rst,
    input              start,
    input      [15:0]  a,
    input      [15:0]  b,
    output reg [31:0]  p,
    output reg         done
);

    // Internal registers for multi-cycle shift-and-add multiplication
    reg        busy;
    reg [4:0]  count;
    reg [31:0] multiplicand_reg;
    reg [15:0] multiplier_reg;
    reg [31:0] product_reg;

    // 16-bit unsigned multi-cycle multiplier
    // - start is sampled when the module is idle
    // - multiplication takes 16 clock cycles
    // - done pulses high for one clock when result is ready
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            busy            <= 1'b0;
            count           <= 5'd0;
            multiplicand_reg<= 32'd0;
            multiplier_reg  <= 16'd0;
            product_reg     <= 32'd0;
            p               <= 32'd0;
            done            <= 1'b0;
        end else begin
            // Default: done is a one-cycle pulse
            done <= 1'b0;

            if (!busy) begin
                // Accept a new operation only when idle
                if (start) begin
                    busy             <= 1'b1;
                    count            <= 5'd0;
                    multiplicand_reg <= {16'd0, a};
                    multiplier_reg   <= b;
                    product_reg      <= 32'd0;
                end
            end else begin
                // Perform one bit of multiplication per cycle
                if (multiplier_reg[0]) begin
                    product_reg <= product_reg + multiplicand_reg;
                end

                // Finish after processing 16 bits
                if (count == 5'd15) begin
                    busy <= 1'b0;
                    done <= 1'b1;

                    // Capture final product including the current cycle addition
                    if (multiplier_reg[0]) begin
                        p <= product_reg + multiplicand_reg;
                    end else begin
                        p <= product_reg;
                    end
                end else begin
                    count            <= count + 5'd1;
                    multiplicand_reg <= multiplicand_reg << 1;
                    multiplier_reg   <= multiplier_reg >> 1;
                end
            end
        end
    end

endmodule