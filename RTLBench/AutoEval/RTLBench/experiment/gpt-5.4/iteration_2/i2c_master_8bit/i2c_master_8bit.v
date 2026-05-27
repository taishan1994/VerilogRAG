module i2c_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] din,
    output reg        sda,
    output reg        scl
);

    // --------------------------------------------------------------------
    // Simple 8-bit I2C master transmitter
    //
    // Operation:
    //   1. Bus idle      : SDA=1, SCL=1
    //   2. START         : SDA goes 1->0 while SCL stays high
    //   3. Send 8 bits   : MSB first, one bit every two clk cycles
    //                      - SCL low : drive current data bit on SDA
    //                      - SCL high: hold SDA stable, bit is clocked out
    //   4. STOP prepare  : hold SDA low with SCL low
    //   5. STOP          : SDA goes 0->1 while SCL is high
    //
    // Notes:
    //   - This module directly drives SDA and SCL as output pins.
    //   - ACK/NACK sampling is not implemented because SDA is output-only.
    //   - A new transfer starts only when 'start' is asserted in IDLE.
    // --------------------------------------------------------------------

    localparam [2:0]
        ST_IDLE      = 3'd0,
        ST_START     = 3'd1,
        ST_BIT_LOW   = 3'd2,
        ST_BIT_HIGH  = 3'd3,
        ST_STOP_LOW  = 3'd4,
        ST_STOP_HIGH = 3'd5;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 8'b0;
            bit_cnt   <= 3'd0;
            sda       <= 1'b1;
            scl       <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    // Bus released high in idle.
                    sda <= 1'b1;
                    scl <= 1'b1;

                    if (start) begin
                        // Latch transmit data at the start of a transfer.
                        shift_reg <= din;
                        bit_cnt   <= 3'd7;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    // START condition: SDA transitions low while SCL remains high.
                    sda   <= 1'b0;
                    scl   <= 1'b1;
                    state <= ST_BIT_LOW;
                end

                ST_BIT_LOW: begin
                    // Put the next data bit on SDA while SCL is low.
                    scl <= 1'b0;
                    sda <= shift_reg[bit_cnt];
                    state <= ST_BIT_HIGH;
                end

                ST_BIT_HIGH: begin
                    // Raise SCL high and hold SDA stable to transmit the bit.
                    scl <= 1'b1;
                    sda <= shift_reg[bit_cnt];

                    if (bit_cnt == 3'd0) begin
                        state <= ST_STOP_LOW;
                    end else begin
                        bit_cnt <= bit_cnt - 3'd1;
                        state   <= ST_BIT_LOW;
                    end
                end

                ST_STOP_LOW: begin
                    // Prepare STOP: keep SDA low while forcing SCL low first.
                    scl   <= 1'b0;
                    sda   <= 1'b0;
                    state <= ST_STOP_HIGH;
                end

                ST_STOP_HIGH: begin
                    // STOP condition: SDA transitions high while SCL is high.
                    scl   <= 1'b1;
                    sda   <= 1'b1;
                    state <= ST_IDLE;
                end

                default: begin
                    state     <= ST_IDLE;
                    shift_reg <= 8'b0;
                    bit_cnt   <= 3'd0;
                    sda       <= 1'b1;
                    scl       <= 1'b1;
                end
            endcase
        end
    end

endmodule