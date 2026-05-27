module i2c_slave_8bit (
    input  wire       clk,   // Local sampling clock
    input  wire       rst,   // Active-high reset
    input  wire       sda,   // I2C serial data
    input  wire       scl,   // I2C serial clock
    output reg  [7:0] dout   // Received 8-bit data
);

    // ------------------------------------------------------------------------
    // Synchronize the asynchronous I2C pins into the local clk domain.
    // A 2-stage synchronizer is used to improve simulation robustness and
    // avoid directly clocking logic from the external I2C pins.
    // ------------------------------------------------------------------------
    reg sda_meta, sda_sync, sda_sync_d;
    reg scl_meta, scl_sync, scl_sync_d;

    // ------------------------------------------------------------------------
    // Receive state
    // active   : reception in progress after START condition
    // bit_cnt  : number of received bits (0 to 7)
    // shift_reg: temporary register used to assemble the incoming byte
    // ------------------------------------------------------------------------
    reg       active;
    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;

    // Edge / condition detection in the clk domain
    wire sda_rise;
    wire sda_fall;
    wire scl_rise;
    wire start_cond;
    wire stop_cond;

    assign sda_rise   = (sda_sync_d == 1'b0) && (sda_sync == 1'b1);
    assign sda_fall   = (sda_sync_d == 1'b1) && (sda_sync == 1'b0);
    assign scl_rise   = (scl_sync_d == 1'b0) && (scl_sync == 1'b1);

    // I2C START: SDA goes low while SCL is high
    assign start_cond = sda_fall && scl_sync;

    // I2C STOP: SDA goes high while SCL is high
    assign stop_cond  = sda_rise && scl_sync;

    // ------------------------------------------------------------------------
    // Main sequential process
    // - Synchronize SDA/SCL
    // - Detect START/STOP conditions
    // - Sample one data bit on each SCL rising edge while active
    //
    // Data is captured MSB-first, which matches standard I2C bit ordering.
    // Only one 8-bit byte is received per START condition.
    // If a STOP occurs before 8 bits are received, dout keeps its previous value.
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sda_meta   <= 1'b1;
            sda_sync   <= 1'b1;
            sda_sync_d <= 1'b1;
            scl_meta   <= 1'b1;
            scl_sync   <= 1'b1;
            scl_sync_d <= 1'b1;

            active     <= 1'b0;
            bit_cnt    <= 3'd0;
            shift_reg  <= 8'd0;
            dout       <= 8'd0;
        end else begin
            // Synchronize asynchronous inputs
            sda_meta   <= sda;
            sda_sync   <= sda_meta;
            sda_sync_d <= sda_sync;

            scl_meta   <= scl;
            scl_sync   <= scl_meta;
            scl_sync_d <= scl_sync;

            // START condition begins a new 8-bit reception
            if (start_cond) begin
                active    <= 1'b1;
                bit_cnt   <= 3'd0;
                shift_reg <= 8'd0;
            end
            // STOP condition ends any ongoing partial reception
            else if (stop_cond) begin
                active   <= 1'b0;
                bit_cnt  <= 3'd0;
            end
            // Sample SDA on each rising edge of SCL while receiving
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