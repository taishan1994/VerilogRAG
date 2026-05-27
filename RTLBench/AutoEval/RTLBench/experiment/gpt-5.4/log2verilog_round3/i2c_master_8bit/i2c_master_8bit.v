module i2c_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] din,
    output reg        sda,
    output reg        scl
);

    // ---------------------------------------------------------------------
    // 8-bit I2C master transmitter
    //
    // This module generates a single I2C write-style transfer consisting of:
    //   1) IDLE  : SDA=1, SCL=1
    //   2) START : SDA transitions 1->0 while SCL=1
    //   3) DATA  : 8 bits transmitted MSB-first
    //              - DATA_LOW  : SCL=0, drive next SDA bit
    //              - DATA_HIGH : SCL=1, hold SDA stable
    //   4) STOP  : SDA transitions 0->1 while SCL=1
    //
    // Notes:
    //   - SDA and SCL are simple output pins in this design.
    //   - ACK/NACK is not sampled because SDA is not bidirectional here.
    //   - A transfer begins on a rising edge of 'start' while in IDLE.
    // ---------------------------------------------------------------------

    localparam [2:0]
        ST_IDLE      = 3'd0,
        ST_START     = 3'd1,
        ST_DATA_LOW  = 3'd2,
        ST_DATA_HIGH = 3'd3,
        ST_STOP_LOW  = 3'd4,
        ST_STOP_HIGH = 3'd5;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;
    reg       start_d;

    wire start_rise;
    assign start_rise = start & ~start_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 8'b0000_0000;
            bit_cnt   <= 3'd0;
            start_d   <= 1'b0;
            sda       <= 1'b1;
            scl       <= 1'b1;
        end else begin
            // Register 'start' for rising-edge detection.
            start_d <= start;

            case (state)
                ST_IDLE: begin
                    // I2C bus idle condition.
                    sda <= 1'b1;
                    scl <= 1'b1;

                    if (start_rise) begin
                        shift_reg <= din;
                        bit_cnt   <= 3'd7;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    // Generate START: SDA goes low while SCL remains high.
                    sda   <= 1'b0;
                    scl   <= 1'b1;
                    state <= ST_DATA_LOW;
                end

                ST_DATA_LOW: begin
                    // Present current data bit while SCL is low.
                    scl   <= 1'b0;
                    sda   <= shift_reg[7];
                    state <= ST_DATA_HIGH;
                end

                ST_DATA_HIGH: begin
                    // Clock the current bit out while SCL is high.
                    scl <= 1'b1;
                    sda <= shift_reg[7];

                    if (bit_cnt == 3'd0) begin
                        state <= ST_STOP_LOW;
                    end else begin
                        shift_reg <= {shift_reg[6:0], 1'b0};
                        bit_cnt   <= bit_cnt - 3'd1;
                        state     <= ST_DATA_LOW;
                    end
                end

                ST_STOP_LOW: begin
                    // Prepare STOP with SDA low and SCL low.
                    scl   <= 1'b0;
                    sda   <= 1'b0;
                    state <= ST_STOP_HIGH;
                end

                ST_STOP_HIGH: begin
                    // Generate STOP: SDA rises while SCL is high.
                    scl   <= 1'b1;
                    sda   <= 1'b1;
                    state <= ST_IDLE;
                end

                default: begin
                    state     <= ST_IDLE;
                    shift_reg <= 8'b0000_0000;
                    bit_cnt   <= 3'd0;
                    sda       <= 1'b1;
                    scl       <= 1'b1;
                end
            endcase
        end
    end

endmodule