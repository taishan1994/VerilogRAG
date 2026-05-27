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
    // Notes:
    // - Since SDA is input-only, this module does not generate ACK/NACK.
    // - No slave address matching is implemented because no address input is
    //   specified in the requirement.
    // - The module detects an I2C START condition and then shifts in 8 bits
    //   on SCL rising edges. After 8 bits are received, dout is updated.
    // - A STOP condition or reset returns the receiver to idle.
    //--------------------------------------------------------------------------

    reg sda_ff1, sda_ff2;
    reg scl_ff1, scl_ff2;

    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;
    reg       busy;

    wire sda_sync;
    wire scl_sync;
    wire scl_rise;
    wire start_cond;
    wire stop_cond;

    assign sda_sync  = sda_ff2;
    assign scl_sync  = scl_ff2;
    assign scl_rise  = (scl_ff2 == 1'b1) && (scl_ff1 == 1'b0);
    assign start_cond = (scl_sync == 1'b1) && (sda_ff1 == 1'b1) && (sda_ff2 == 1'b0);
    assign stop_cond  = (scl_sync == 1'b1) && (sda_ff1 == 1'b0) && (sda_ff2 == 1'b1);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_ff1   <= 1'b1;
            sda_ff2   <= 1'b1;
            scl_ff1   <= 1'b1;
            scl_ff2   <= 1'b1;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            dout      <= 8'd0;
            busy      <= 1'b0;
        end else begin
            // Synchronize asynchronous I2C inputs into clk domain
            sda_ff1 <= sda;
            sda_ff2 <= sda_ff1;
            scl_ff1 <= scl;
            scl_ff2 <= scl_ff1;

            // Detect START condition: SDA falls while SCL is high
            if (start_cond) begin
                busy      <= 1'b1;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // Detect STOP condition: SDA rises while SCL is high
            else if (stop_cond) begin
                busy    <= 1'b0;
                bit_cnt <= 3'd0;
            end
            // Shift in 8 bits on SCL rising edge
            else if (busy && scl_rise) begin
                shift_reg <= {shift_reg[6:0], sda_sync};

                if (bit_cnt == 3'd7) begin
                    dout    <= {shift_reg[6:0], sda_sync};
                    bit_cnt <= 3'd0;
                    busy    <= 1'b0;
                end else begin
                    bit_cnt <= bit_cnt + 3'd1;
                end
            end
        end
    end

endmodule