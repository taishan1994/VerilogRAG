module i2c_slave_8bit (
    input        clk,
    input        rst,
    input        sda,
    input        scl,
    output reg [7:0] dout
);

    //--------------------------------------------------------------------------
    // 8-bit I2C slave-style receiver
    //
    // Function:
    // - Detects an I2C START condition: SDA falls while SCL is high.
    // - After START, samples SDA on each detected rising edge of SCL.
    // - Receives exactly 8 bits, MSB first.
    // - Updates dout only after a complete 8-bit transfer.
    // - Detects an I2C STOP condition: SDA rises while SCL is high.
    // - If STOP occurs before 8 bits are received, the partial byte is discarded
    //   and dout keeps its previous valid value.
    //
    // Notes:
    // - SDA is input-only, so ACK/NACK driving is not implemented.
    // - No address phase is implemented because the required interface only
    //   exposes SDA, SCL, and an 8-bit data output.
    // - The asynchronous I2C pins are synchronized into the clk domain for
    //   simulation-friendly and race-free behavior.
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

    assign sda_sync = sda_ff2;
    assign scl_sync = scl_ff2;

    assign sda_rise = ( sda_ff2 && !sda_ff1);
    assign sda_fall = (!sda_ff2 &&  sda_ff1);
    assign scl_rise = (!scl_ff2 &&  scl_ff1);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_ff1    <= 1'b1;
            sda_ff2    <= 1'b1;
            scl_ff1    <= 1'b1;
            scl_ff2    <= 1'b1;
            receiving  <= 1'b0;
            bit_cnt    <= 3'd0;
            shift_reg  <= 8'd0;
            dout       <= 8'd0;
        end else begin
            // Synchronize asynchronous I2C inputs into clk domain.
            sda_ff2 <= sda_ff1;
            sda_ff1 <= sda;
            scl_ff2 <= scl_ff1;
            scl_ff1 <= scl;

            // START condition: SDA falls while SCL is high.
            if (sda_fall && scl_sync) begin
                receiving <= 1'b1;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // STOP condition: SDA rises while SCL is high.
            else if (sda_rise && scl_sync) begin
                receiving <= 1'b0;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // Sample one data bit on each SCL rising edge while receiving.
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