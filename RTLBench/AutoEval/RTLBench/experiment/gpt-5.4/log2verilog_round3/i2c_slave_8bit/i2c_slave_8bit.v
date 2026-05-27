module i2c_slave_8bit (
    input        clk,
    input        rst,
    input        sda,
    input        scl,
    output reg [7:0] dout
);

    //--------------------------------------------------------------------------
    // Simple 8-bit I2C slave receiver
    //
    // Behavior:
    //   * Detect START  when SDA falls while SCL is high
    //   * After START, sample SDA on each SCL rising edge
    //   * Shift in 8 bits, MSB first
    //   * Update dout only after a full 8-bit byte is received
    //   * Detect STOP when SDA rises while SCL is high
    //   * If STOP occurs before 8 bits are received, discard the partial byte
    //
    // Notes:
    //   * This module only receives one 8-bit data field.
    //   * No address decode or ACK/NACK drive is implemented.
    //   * SDA and SCL are asynchronous to clk, so they are synchronized first.
    //--------------------------------------------------------------------------

    reg sda_ff1, sda_ff2;
    reg scl_ff1, scl_ff2;

    reg       receiving;
    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;

    wire sda_sync;
    wire scl_sync;
    wire sda_rise;
    wire sda_fall;
    wire scl_rise;

    // Stable synchronized versions of the I2C pins
    assign sda_sync = sda_ff2;
    assign scl_sync = scl_ff2;

    // Edge detection in the clk domain:
    // ff2 = previous synchronized value
    // ff1 = latest sampled value
    assign sda_rise = (~sda_ff2) & sda_ff1;
    assign sda_fall = sda_ff2 & (~sda_ff1);
    assign scl_rise = (~scl_ff2) & scl_ff1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_ff1   <= 1'b1;
            sda_ff2   <= 1'b1;
            scl_ff1   <= 1'b1;
            scl_ff2   <= 1'b1;
            receiving <= 1'b0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            dout      <= 8'd0;
        end else begin
            // Synchronize asynchronous inputs
            sda_ff1 <= sda;
            sda_ff2 <= sda_ff1;
            scl_ff1 <= scl;
            scl_ff2 <= scl_ff1;

            // START: SDA goes low while SCL is high
            if (sda_fall && scl_sync) begin
                receiving <= 1'b1;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // STOP: SDA goes high while SCL is high
            else if (sda_rise && scl_sync) begin
                receiving <= 1'b0;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // Receive 8 bits on rising edges of SCL
            else if (receiving && scl_rise) begin
                shift_reg <= {shift_reg[6:0], sda_sync};

                if (bit_cnt == 3'd7) begin
                    dout      <= {shift_reg[6:0], sda_sync};
                    receiving <= 1'b0;
                    bit_cnt   <= 3'd0;
                end else begin
                    bit_cnt <= bit_cnt + 3'd1;
                end
            end
        end
    end

endmodule