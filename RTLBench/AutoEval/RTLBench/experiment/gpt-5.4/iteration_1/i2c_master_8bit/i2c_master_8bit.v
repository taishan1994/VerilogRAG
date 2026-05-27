module i2c_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] din,
    output reg        sda,
    output reg        scl
);

    // --------------------------------------------------------------------
    // 8-bit I2C master transmitter
    // --------------------------------------------------------------------
    // Function:
    //   1. Wait in IDLE with SDA=1 and SCL=1
    //   2. On 'start', generate an I2C START condition
    //   3. Transmit 8 bits from din[7:0], MSB first
    //   4. Generate an I2C STOP condition
    //
    // Notes:
    //   - This module drives SDA and SCL directly as simple outputs.
    //   - ACK/NACK sampling is not implemented because SDA is output-only.
    //   - One FSM state corresponds to one clk cycle.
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
            shift_reg <= 8'd0;
            bit_cnt   <= 3'd0;
            sda       <= 1'b1;
            scl       <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    // I2C bus idle: both lines high
                    sda <= 1'b1;
                    scl <= 1'b1;

                    if (start) begin
                        shift_reg <= din;
                        bit_cnt   <= 3'd7;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    // START condition: SDA transitions high-to-low while SCL is high
                    sda   <= 1'b0;
                    scl   <= 1'b1;
                    state <= ST_BIT_LOW;
                end

                ST_BIT_LOW: begin
                    // Drive SCL low, then place the current data bit on SDA.
                    // Data is stable while SCL is low before the rising edge.
                    scl   <= 1'b0;
                    sda   <= shift_reg[bit_cnt];
                    state <= ST_BIT_HIGH;
                end

                ST_BIT_HIGH: begin
                    // Raise SCL high to clock out the current bit.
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
                    // Prepare STOP condition with SDA low while SCL is low.
                    scl   <= 1'b0;
                    sda   <= 1'b0;
                    state <= ST_STOP_HIGH;
                end

                ST_STOP_HIGH: begin
                    // STOP condition: SDA transitions low-to-high while SCL is high.
                    scl   <= 1'b1;
                    sda   <= 1'b1;
                    state <= ST_IDLE;
                end

                default: begin
                    state     <= ST_IDLE;
                    shift_reg <= 8'd0;
                    bit_cnt   <= 3'd0;
                    sda       <= 1'b1;
                    scl       <= 1'b1;
                end
            endcase
        end
    end

endmodule