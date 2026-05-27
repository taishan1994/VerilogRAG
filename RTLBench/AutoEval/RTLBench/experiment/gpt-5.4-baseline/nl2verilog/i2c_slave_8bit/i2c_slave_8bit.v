module i2c_slave_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       sda,
    input  wire       scl,
    output reg [7:0]  dout
);

    // Synchronizers for asynchronous I2C signals into clk domain
    reg [2:0] sda_sync;
    reg [2:0] scl_sync;

    // Internal registers
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;
    reg       receiving;

    // Edge / condition detection in clk domain
    wire sda_fall;
    wire sda_rise;
    wire scl_rise;
    wire start_cond;
    wire stop_cond;

    assign sda_fall   = (sda_sync[2:1] == 2'b10);
    assign sda_rise   = (sda_sync[2:1] == 2'b01);
    assign scl_rise   = (scl_sync[2:1] == 2'b01);

    // I2C START: SDA falls while SCL is high
    assign start_cond = sda_fall && scl_sync[2];

    // I2C STOP: SDA rises while SCL is high
    assign stop_cond  = sda_rise && scl_sync[2];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_sync  <= 3'b111;
            scl_sync  <= 3'b111;
            shift_reg <= 8'b00000000;
            bit_cnt   <= 3'b000;
            receiving <= 1'b0;
            dout      <= 8'b00000000;
        end else begin
            // Synchronize external I2C lines
            sda_sync <= {sda_sync[1:0], sda};
            scl_sync <= {scl_sync[1:0], scl};

            // Detect I2C bus conditions and receive data
            if (start_cond) begin
                // Begin a new 8-bit reception after START
                receiving <= 1'b1;
                bit_cnt   <= 3'b000;
            end else if (stop_cond) begin
                // End reception on STOP
                receiving <= 1'b0;
                bit_cnt   <= 3'b000;
            end else if (receiving && scl_rise) begin
                // Sample SDA on SCL rising edge, MSB first
                shift_reg <= {shift_reg[6:0], sda_sync[2]};

                if (bit_cnt == 3'd7) begin
                    dout      <= {shift_reg[6:0], sda_sync[2]};
                    receiving <= 1'b0;
                    bit_cnt   <= 3'b000;
                end else begin
                    bit_cnt <= bit_cnt + 3'd1;
                end
            end
        end
    end

endmodule