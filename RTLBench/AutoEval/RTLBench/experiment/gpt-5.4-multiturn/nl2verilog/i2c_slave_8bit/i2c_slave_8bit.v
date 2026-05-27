module i2c_slave_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       sda,
    input  wire       scl,
    output reg [7:0]  dout
);

    // Synchronizers for asynchronous I2C pins
    reg sda_ff1, sda_ff2;
    reg scl_ff1, scl_ff2;

    // Delayed versions for edge/start/stop detection
    reg sda_prev;
    reg scl_prev;

    // Internal receive logic
    reg        active;
    reg [2:0]  bit_cnt;
    reg [7:0]  shift_reg;

    wire sda_sync;
    wire scl_sync;
    wire scl_rise;
    wire start_cond;
    wire stop_cond;

    assign sda_sync   = sda_ff2;
    assign scl_sync   = scl_ff2;
    assign scl_rise   = (scl_prev == 1'b0) && (scl_sync == 1'b1);
    assign start_cond = (sda_prev == 1'b1) && (sda_sync == 1'b0) && (scl_sync == 1'b1);
    assign stop_cond  = (sda_prev == 1'b0) && (sda_sync == 1'b1) && (scl_sync == 1'b1);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_ff1   <= 1'b1;
            sda_ff2   <= 1'b1;
            scl_ff1   <= 1'b1;
            scl_ff2   <= 1'b1;
            sda_prev  <= 1'b1;
            scl_prev  <= 1'b1;
            active    <= 1'b0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            dout      <= 8'd0;
        end else begin
            // 2-flop synchronization
            sda_ff1 <= sda;
            sda_ff2 <= sda_ff1;
            scl_ff1 <= scl;
            scl_ff2 <= scl_ff1;

            // Save previous synchronized values
            sda_prev <= sda_sync;
            scl_prev <= scl_sync;

            // Detect I2C start condition: SDA falls while SCL is high
            if (start_cond) begin
                active    <= 1'b1;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // Detect I2C stop condition: SDA rises while SCL is high
            else if (stop_cond) begin
                active <= 1'b0;
            end
            // Shift in 8 data bits on SCL rising edge
            else if (active && scl_rise) begin
                shift_reg <= {shift_reg[6:0], sda_sync};

                if (bit_cnt == 3'd7) begin
                    dout    <= {shift_reg[6:0], sda_sync};
                    active  <= 1'b0;
                    bit_cnt <= 3'd0;
                end else begin
                    bit_cnt <= bit_cnt + 3'd1;
                end
            end
        end
    end

endmodule