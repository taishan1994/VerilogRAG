// 8-bit I2C master transmitter
// Function:
// - Generates an I2C START condition
// - Transmits 8 bits from din, MSB first
// - Generates an I2C STOP condition
//
// Notes:
// - Simple write-only master: no ACK phase is implemented
// - SDA/SCL are modeled as actively driven outputs
// - Timing is generated from clk using a programmable divider
//
// Verilog-2001 compliant

module i2c_master_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] din,
    output reg        sda,
    output reg        scl
);

    // Number of clk cycles per internal I2C timing step.
    // Each transmitted bit uses two steps:
    //   1) SCL low, present data on SDA
    //   2) SCL high, hold data stable
    parameter CLK_DIV = 250;

    // FSM state encoding
    localparam [2:0]
        ST_IDLE     = 3'd0,
        ST_START    = 3'd1,
        ST_BIT_LOW  = 3'd2,
        ST_BIT_HIGH = 3'd3,
        ST_STOP_0   = 3'd4,
        ST_STOP_1   = 3'd5,
        ST_STOP_2   = 3'd6,
        ST_DONE     = 3'd7;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;
    reg [15:0] clk_div_cnt;

    wire step_en;

    assign step_en = (clk_div_cnt == (CLK_DIV - 1));

    // Clock divider:
    // Runs only while the FSM is active. In IDLE the divider is held at zero
    // so a new transfer starts with a clean timing boundary.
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

    // Main FSM and output control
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
                    // I2C bus idle: both lines high
                    sda     <= 1'b1;
                    scl     <= 1'b1;
                    bit_cnt <= 3'd7;

                    if (start) begin
                        shift_reg <= din;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    // START condition: SDA falls while SCL is high
                    sda <= 1'b0;
                    scl <= 1'b1;

                    if (step_en) begin
                        state <= ST_BIT_LOW;
                    end
                end

                ST_BIT_LOW: begin
                    // SCL low phase: place current data bit on SDA
                    scl <= 1'b0;
                    sda <= shift_reg[bit_cnt];

                    if (step_en) begin
                        state <= ST_BIT_HIGH;
                    end
                end

                ST_BIT_HIGH: begin
                    // SCL high phase: data remains stable on SDA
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
                    // Prepare STOP: force SDA low while SCL is low
                    scl <= 1'b0;
                    sda <= 1'b0;

                    if (step_en) begin
                        state <= ST_STOP_1;
                    end
                end

                ST_STOP_1: begin
                    // Raise SCL first while keeping SDA low
                    scl <= 1'b1;
                    sda <= 1'b0;

                    if (step_en) begin
                        state <= ST_STOP_2;
                    end
                end

                ST_STOP_2: begin
                    // STOP condition: SDA rises while SCL is high
                    scl <= 1'b1;
                    sda <= 1'b1;

                    if (step_en) begin
                        state <= ST_DONE;
                    end
                end

                ST_DONE: begin
                    // Bus returns to idle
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