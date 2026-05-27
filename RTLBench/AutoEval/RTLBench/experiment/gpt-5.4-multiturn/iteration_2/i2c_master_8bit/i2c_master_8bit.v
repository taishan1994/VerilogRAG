// 8-bit I2C master transmitter
// Verilog-2001
//
// Function:
// - Waits in IDLE with SDA=1 and SCL=1
// - On start, latches din[7:0]
// - Generates an I2C START condition
// - Shifts out 8 bits, MSB first
// - Generates an I2C STOP condition
//
// Notes:
// - This is a simple transmit-only master
// - No ACK/NACK sampling is implemented
// - SDA and SCL are modeled as driven outputs for simplicity
// - Transfer timing is derived from clk using CLK_DIV

module i2c_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] din,
    output reg        sda,
    output reg        scl
);

    // Number of clk cycles for one internal timing phase.
    // One data bit uses:
    //   phase 1: SCL low, data placed on SDA
    //   phase 2: SCL high, data held stable
    parameter integer CLK_DIV = 250;

    // State encoding
    localparam [2:0]
        ST_IDLE     = 3'd0,
        ST_START    = 3'd1,
        ST_BIT_LOW  = 3'd2,
        ST_BIT_HIGH = 3'd3,
        ST_STOP_0   = 3'd4,
        ST_STOP_1   = 3'd5,
        ST_STOP_2   = 3'd6,
        ST_DONE     = 3'd7;

    reg [2:0]  state;
    reg [7:0]  shift_reg;
    reg [2:0]  bit_cnt;
    reg [15:0] clk_div_cnt;

    wire step_en;

    assign step_en = (clk_div_cnt == (CLK_DIV - 1));

    // Clock divider
    // Held at zero in IDLE so a new transfer begins from a clean boundary.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clk_div_cnt <= 16'd0;
        end else begin
            if (state == ST_IDLE) begin
                clk_div_cnt <= 16'd0;
            end else if (step_en) begin
                clk_div_cnt <= 16'd0;
            end else begin
                clk_div_cnt <= clk_div_cnt + 16'd1;
            end
        end
    end

    // Main FSM
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            shift_reg <= 8'd0;
            bit_cnt   <= 3'd7;
            sda       <= 1'b1;
            scl       <= 1'b1;
        end else begin
            case (state)
                ST_IDLE: begin
                    // Bus idle condition
                    sda     <= 1'b1;
                    scl     <= 1'b1;
                    bit_cnt <= 3'd7;

                    if (start) begin
                        shift_reg <= din;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    // START: SDA goes low while SCL remains high
                    sda <= 1'b0;
                    scl <= 1'b1;

                    if (step_en) begin
                        state <= ST_BIT_LOW;
                    end
                end

                ST_BIT_LOW: begin
                    // Drive current bit during SCL low phase
                    scl <= 1'b0;
                    sda <= shift_reg[bit_cnt];

                    if (step_en) begin
                        state <= ST_BIT_HIGH;
                    end
                end

                ST_BIT_HIGH: begin
                    // Hold current bit stable while SCL is high
                    scl <= 1'b1;
                    sda <= shift_reg[bit_cnt];

                    if (step_en) begin
                        if (bit_cnt == 3'd0) begin
                            state <= ST_STOP_0;
                        end else begin
                            bit_cnt <= bit_cnt - 3'd1;
                            state   <= ST_BIT_LOW;
                        end
                    end
                end

                ST_STOP_0: begin
                    // Prepare STOP: keep SDA low while SCL is low
                    scl <= 1'b0;
                    sda <= 1'b0;

                    if (step_en) begin
                        state <= ST_STOP_1;
                    end
                end

                ST_STOP_1: begin
                    // Raise SCL first, keep SDA low
                    scl <= 1'b1;
                    sda <= 1'b0;

                    if (step_en) begin
                        state <= ST_STOP_2;
                    end
                end

                ST_STOP_2: begin
                    // STOP: SDA rises while SCL is high
                    scl <= 1'b1;
                    sda <= 1'b1;

                    if (step_en) begin
                        state <= ST_DONE;
                    end
                end

                ST_DONE: begin
                    // Return to idle bus state
                    scl <= 1'b1;
                    sda <= 1'b1;

                    if (step_en) begin
                        state <= ST_IDLE;
                    end
                end

                default: begin
                    state     <= ST_IDLE;
                    shift_reg <= 8'd0;
                    bit_cnt   <= 3'd7;
                    sda       <= 1'b1;
                    scl       <= 1'b1;
                end
            endcase
        end
    end

endmodule