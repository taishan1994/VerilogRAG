module iot_node_controller (
    input  wire clk,     // System clock
    input  wire rst,     // Active-high synchronous reset
    input  wire sensor,  // Sensor trigger input
    input  wire tx_en,   // Transmit enable
    output reg  tx,      // Serial transmit output
    output reg  sleep    // Sleep mode indicator
);

    // -------------------------------------------------------------------------
    // Parameters
    // -------------------------------------------------------------------------
    parameter DATA_WIDTH = 8;

    // Example payload transmitted when a sensor event is detected.
    // This represents "collected data" for the simple IoT node controller.
    parameter [DATA_WIDTH-1:0] SENSOR_PAYLOAD = 8'b1010_1101;

    // FSM states
    parameter [1:0] ST_IDLE     = 2'b00;
    parameter [1:0] ST_TRANSMIT = 2'b01;
    parameter [1:0] ST_SLEEP    = 2'b10;

    // -------------------------------------------------------------------------
    // Internal registers
    // -------------------------------------------------------------------------
    reg [1:0] state;
    reg [DATA_WIDTH-1:0] data_reg;
    reg [3:0] bit_cnt;
    reg sensor_d;

    // Rising-edge detect for sensor input
    wire sensor_rise;
    assign sensor_rise = sensor & ~sensor_d;

    // -------------------------------------------------------------------------
    // Sequential logic
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            state    <= ST_IDLE;
            data_reg <= {DATA_WIDTH{1'b0}};
            bit_cnt  <= 4'd0;
            sensor_d <= 1'b0;
            tx       <= 1'b1;  // Idle line level
            sleep    <= 1'b0;
        end else begin
            // Delay register for edge detection
            sensor_d <= sensor;

            case (state)
                // -------------------------------------------------------------
                // IDLE:
                // Wait for a sensor trigger. If detected and transmission is
                // enabled, load data and start serial transmission.
                // -------------------------------------------------------------
                ST_IDLE: begin
                    tx    <= 1'b1;
                    sleep <= 1'b0;
                    bit_cnt <= 4'd0;

                    if (sensor_rise && tx_en) begin
                        data_reg <= SENSOR_PAYLOAD;
                        tx       <= SENSOR_PAYLOAD[DATA_WIDTH-1];
                        bit_cnt  <= 4'd1;
                        state    <= ST_TRANSMIT;
                    end
                end

                // -------------------------------------------------------------
                // TRANSMIT:
                // Shift out one bit per clock, MSB first.
                // After the last bit is transmitted, enter sleep mode.
                // -------------------------------------------------------------
                ST_TRANSMIT: begin
                    sleep <= 1'b0;

                    if (bit_cnt < DATA_WIDTH) begin
                        tx      <= data_reg[DATA_WIDTH-1-bit_cnt];
                        bit_cnt <= bit_cnt + 1'b1;
                    end else begin
                        tx      <= 1'b1;
                        bit_cnt <= 4'd0;
                        state   <= ST_SLEEP;
                        sleep   <= 1'b1;
                    end
                end

                // -------------------------------------------------------------
                // SLEEP:
                // Remain in sleep mode until the sensor input returns low.
                // Then go back to IDLE and wait for the next trigger.
                // -------------------------------------------------------------
                ST_SLEEP: begin
                    tx    <= 1'b1;
                    sleep <= 1'b1;

                    if (!sensor) begin
                        state <= ST_IDLE;
                        sleep <= 1'b0;
                    end
                end

                default: begin
                    state    <= ST_IDLE;
                    data_reg <= {DATA_WIDTH{1'b0}};
                    bit_cnt  <= 4'd0;
                    tx       <= 1'b1;
                    sleep    <= 1'b0;
                end
            endcase
        end
    end

endmodule