module i2c_slave_8bit (
    input  wire      clk,
    input  wire      rst,
    input  wire      sda,
    input  wire      scl,
    output reg [7:0] dout
);

    // Previous sampled values of the I2C pins
    reg sda_d;
    reg scl_d;

    // Receive control
    reg       active;
    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;

    wire scl_rise;
    wire start_cond;
    wire stop_cond;

    // I2C protocol events sampled in the local clk domain
    assign scl_rise   = (~scl_d) &  scl;
    assign start_cond = ( sda_d) & (~sda) &  scl;  // SDA: 1->0 while SCL=1
    assign stop_cond  = (~sda_d) &  sda  &  scl;   // SDA: 0->1 while SCL=1

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_d     <= 1'b1;
            scl_d     <= 1'b1;
            active    <= 1'b0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            dout      <= 8'd0;
        end else begin
            // Sample current external I2C pins for edge/condition detection
            sda_d <= sda;
            scl_d <= scl;

            // START condition begins a new 8-bit reception
            if (start_cond) begin
                active    <= 1'b1;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // STOP condition ends the current transfer without changing dout
            else if (stop_cond) begin
                active <= 1'b0;
            end
            // Shift one data bit on each SCL rising edge while active
            else if (active && scl_rise) begin
                shift_reg <= {shift_reg[6:0], sda};

                if (bit_cnt == 3'd7) begin
                    dout    <= {shift_reg[6:0], sda};
                    active  <= 1'b0;
                    bit_cnt <= 3'd0;
                end else begin
                    bit_cnt <= bit_cnt + 3'd1;
                end
            end
        end
    end

endmodule