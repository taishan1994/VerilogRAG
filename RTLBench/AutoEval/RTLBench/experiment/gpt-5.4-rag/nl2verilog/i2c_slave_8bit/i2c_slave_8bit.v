module i2c_slave_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       sda,
    input  wire       scl,
    output reg [7:0]  dout
);

    // Synchronizers for asynchronous I2C signals
    reg [1:0] sda_sync;
    reg [1:0] scl_sync;

    // Delayed synchronized signals for edge detection
    reg sda_d;
    reg scl_d;

    // Internal receive logic
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;
    reg       receiving;

    wire sda_rise;
    wire sda_fall;
    wire scl_rise;
    wire scl_high;
    wire start_cond;
    wire stop_cond;

    assign sda_rise   = (sda_d == 1'b0) && (sda_sync[1] == 1'b1);
    assign sda_fall   = (sda_d == 1'b1) && (sda_sync[1] == 1'b0);
    assign scl_rise   = (scl_d == 1'b0) && (scl_sync[1] == 1'b1);
    assign scl_high   = scl_sync[1];
    assign start_cond = sda_fall && scl_high;
    assign stop_cond  = sda_rise && scl_high;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_sync   <= 2'b11;
            scl_sync   <= 2'b11;
            sda_d      <= 1'b1;
            scl_d      <= 1'b1;
            shift_reg  <= 8'b0;
            bit_cnt    <= 3'b0;
            receiving  <= 1'b0;
            dout       <= 8'b0;
        end else begin
            // Synchronize external I2C signals into clk domain
            sda_sync <= {sda_sync[0], sda};
            scl_sync <= {scl_sync[0], scl};

            // Store previous synchronized values for edge detection
            sda_d <= sda_sync[1];
            scl_d <= scl_sync[1];

            // Detect I2C START condition: SDA falls while SCL is high
            if (start_cond) begin
                receiving <= 1'b1;
                bit_cnt   <= 3'b0;
            end
            // Detect I2C STOP condition: SDA rises while SCL is high
            else if (stop_cond) begin
                receiving <= 1'b0;
            end
            // Shift in 8 data bits on SCL rising edge
            else if (receiving && scl_rise) begin
                shift_reg <= {shift_reg[6:0], sda_sync[1]};

                if (bit_cnt == 3'd7) begin
                    dout      <= {shift_reg[6:0], sda_sync[1]};
                    bit_cnt   <= 3'b0;
                    receiving <= 1'b0;
                end else begin
                    bit_cnt <= bit_cnt + 3'd1;
                end
            end
        end
    end

endmodule