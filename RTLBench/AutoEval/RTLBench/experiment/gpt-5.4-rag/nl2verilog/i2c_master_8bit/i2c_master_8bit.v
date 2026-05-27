module i2c_master_8bit (
    clk,
    rst,
    start,
    din,
    sda,
    scl
);

    input        clk;
    input        rst;
    input        start;
    input  [7:0] din;
    output       sda;
    output       scl;

    //--------------------------------------------------------------------------
    // Simple 8-bit I2C master transmitter
    //
    // Behavior:
    //   - Idle bus state: SDA=1, SCL=1
    //   - On a rising request of 'start' while idle, latch din[7:0]
    //   - Generate:
    //         START
    //         8 data bits, MSB first
    //         STOP
    //
    // Notes:
    //   - This module only drives SDA/SCL as push-pull outputs because the
    //     interface requires output pins only.
    //   - No ACK/NACK sampling is implemented because SDA is not bidirectional.
    //--------------------------------------------------------------------------

    parameter integer CLK_DIV = 250;

    localparam [3:0]
        ST_IDLE       = 4'd0,
        ST_START_A    = 4'd1,
        ST_START_B    = 4'd2,
        ST_BIT_SETUP  = 4'd3,
        ST_BIT_HIGH   = 4'd4,
        ST_BIT_LOW    = 4'd5,
        ST_STOP_A     = 4'd6,
        ST_STOP_B     = 4'd7;

    reg [3:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;

    reg sda_reg;
    reg scl_reg;

    reg [15:0] clk_cnt;
    wire tick;

    reg start_d;

    assign sda = sda_reg;
    assign scl = scl_reg;

    assign tick = (clk_cnt == (CLK_DIV - 1));

    // Start edge detect
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            start_d <= 1'b0;
        end else begin
            start_d <= start;
        end
    end

    // Clock divider used to slow down the I2C waveform relative to clk
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clk_cnt <= 16'd0;
        end else begin
            if (state == ST_IDLE) begin
                clk_cnt <= 16'd0;
            end else if (tick) begin
                clk_cnt <= 16'd0;
            end else begin
                clk_cnt <= clk_cnt + 16'd1;
            end
        end
    end

    // Main FSM
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 8'h00;
            bit_cnt   <= 3'd7;
            sda_reg   <= 1'b1;
            scl_reg   <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    // Bus released high in idle
                    sda_reg <= 1'b1;
                    scl_reg <= 1'b1;
                    bit_cnt <= 3'd7;

                    if (start && !start_d) begin
                        shift_reg <= din;
                        state     <= ST_START_A;
                    end
                end

                ST_START_A: begin
                    // START condition: SDA goes low while SCL stays high
                    if (tick) begin
                        sda_reg <= 1'b0;
                        scl_reg <= 1'b1;
                        state   <= ST_START_B;
                    end
                end

                ST_START_B: begin
                    // Pull SCL low to begin data transfer
                    if (tick) begin
                        sda_reg <= shift_reg[7];
                        scl_reg <= 1'b0;
                        state   <= ST_BIT_HIGH;
                    end
                end

                ST_BIT_SETUP: begin
                    // Present next data bit while SCL is low
                    if (tick) begin
                        sda_reg <= shift_reg[7];
                        scl_reg <= 1'b0;
                        state   <= ST_BIT_HIGH;
                    end
                end

                ST_BIT_HIGH: begin
                    // Clock high: receiver samples SDA
                    if (tick) begin
                        scl_reg <= 1'b1;
                        state   <= ST_BIT_LOW;
                    end
                end

                ST_BIT_LOW: begin
                    // Complete the clock pulse, then either continue or stop
                    if (tick) begin
                        scl_reg <= 1'b0;

                        if (bit_cnt == 3'd0) begin
                            state <= ST_STOP_A;
                        end else begin
                            shift_reg <= {shift_reg[6:0], 1'b0};
                            bit_cnt   <= bit_cnt - 3'd1;
                            state     <= ST_BIT_SETUP;
                        end
                    end
                end

                ST_STOP_A: begin
                    // Prepare STOP: keep SDA low, bring SCL high
                    if (tick) begin
                        sda_reg <= 1'b0;
                        scl_reg <= 1'b1;
                        state   <= ST_STOP_B;
                    end
                end

                ST_STOP_B: begin
                    // STOP condition: SDA goes high while SCL is high
                    if (tick) begin
                        sda_reg <= 1'b1;
                        scl_reg <= 1'b1;
                        state   <= ST_IDLE;
                    end
                end

                default: begin
                    state     <= ST_IDLE;
                    shift_reg <= 8'h00;
                    bit_cnt   <= 3'd7;
                    sda_reg   <= 1'b1;
                    scl_reg   <= 1'b1;
                end
            endcase
        end
    end

endmodule