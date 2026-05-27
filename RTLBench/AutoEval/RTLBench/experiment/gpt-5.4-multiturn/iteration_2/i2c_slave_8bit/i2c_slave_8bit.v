module i2c_slave_8bit (
    input  wire       clk,   // Unused local clock; included to match required interface
    input  wire       rst,   // Active-high reset
    input  wire       sda,   // I2C serial data
    input  wire       scl,   // I2C serial clock
    output reg  [7:0] dout   // Received 8-bit data
);

    // Track previous pin values so START/STOP/SCL rising edge can be detected
    reg sda_prev;
    reg scl_prev;

    // Receive state
    reg       active;
    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;

    // Single event-driven process:
    // - START  : SDA 1->0 while SCL is high
    // - STOP   : SDA 0->1 while SCL is high
    // - DATA   : sample SDA on SCL rising edge
    //
    // This implementation uses the I2C pins directly so it does not miss bus
    // activity if clk is unrelated to the I2C timing.
    always @(posedge rst or posedge scl or posedge sda or negedge sda) begin
        if (rst) begin
            sda_prev  <= 1'b1;
            scl_prev  <= 1'b1;
            active    <= 1'b0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            dout      <= 8'd0;
        end else begin
            // Detect START condition: SDA falls while SCL is high
            if ((sda_prev == 1'b1) && (sda == 1'b0) && (scl == 1'b1)) begin
                active    <= 1'b1;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // Detect STOP condition: SDA rises while SCL is high
            else if ((sda_prev == 1'b0) && (sda == 1'b1) && (scl == 1'b1)) begin
                active <= 1'b0;
            end
            // Sample one data bit on each SCL rising edge while active
            else if ((scl_prev == 1'b0) && (scl == 1'b1) && active) begin
                shift_reg <= {shift_reg[6:0], sda};

                if (bit_cnt == 3'd7) begin
                    dout    <= {shift_reg[6:0], sda};
                    active  <= 1'b0;
                    bit_cnt <= 3'd0;
                end else begin
                    bit_cnt <= bit_cnt + 3'd1;
                end
            end

            // Update previous sampled pin values
            sda_prev <= sda;
            scl_prev <= scl;
        end
    end

endmodule