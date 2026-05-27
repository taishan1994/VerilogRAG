module i2c_slave_8bit (
    input        clk,
    input        rst,
    input        sda,
    input        scl,
    output reg [7:0] dout
);

    //--------------------------------------------------------------------------
    // Simple 8-bit I2C slave-style receiver
    //
    // Behavior:
    // - Detects START when SDA falls while SCL is high.
    // - After START, samples SDA on each rising edge of SCL.
    // - After 8 bits are received, updates dout.
    // - Detects STOP when SDA rises while SCL is high.
    // - If a transfer is interrupted before 8 bits, dout keeps its last value.
    //
    // Notes:
    // - No ACK/NACK generation is implemented because SDA is input-only.
    // - No address matching is implemented because no address port is provided.
    // - The clk input is kept to match the required interface, but the receive
    //   path uses the I2C bus timing directly for correct serial capture.
    //--------------------------------------------------------------------------

    reg       receiving;
    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;

    // clk is intentionally unused in this minimal interface-compliant design.
    wire unused_clk;
    assign unused_clk = clk;

    // Detect START condition: SDA goes low while SCL is high.
    always @(negedge sda or posedge rst) begin
        if (rst) begin
            receiving <= 1'b0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
        end else if (scl) begin
            receiving <= 1'b1;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
        end
    end

    // Detect STOP condition: SDA goes high while SCL is high.
    always @(posedge sda or posedge rst) begin
        if (rst) begin
            receiving <= 1'b0;
            bit_cnt   <= 3'd0;
        end else if (scl) begin
            receiving <= 1'b0;
            bit_cnt   <= 3'd0;
        end
    end

    // Shift in one bit on each SCL rising edge while receiving.
    // I2C sends MSB first, so shift left and insert SDA at LSB.
    always @(posedge scl or posedge rst) begin
        if (rst) begin
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            dout      <= 8'd0;
        end else if (receiving) begin
            shift_reg <= {shift_reg[6:0], sda};

            if (bit_cnt == 3'd7) begin
                dout      <= {shift_reg[6:0], sda};
                bit_cnt   <= 3'd0;
                receiving <= 1'b0;
            end else begin
                bit_cnt <= bit_cnt + 3'd1;
            end
        end
    end

endmodule