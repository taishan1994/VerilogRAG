module iot_node_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire tx_en,
    output reg  tx,
    output reg  sleep
);

    // State encoding
    localparam [1:0]
        ST_IDLE     = 2'b00,
        ST_COLLECT  = 2'b01,
        ST_TRANSMIT = 2'b10,
        ST_SLEEP    = 2'b11;

    reg [1:0] state;
    reg [7:0] data_shift;
    reg [2:0] bit_cnt;
    reg       sensor_d;

    wire sensor_rise;

    assign sensor_rise = sensor & ~sensor_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= ST_IDLE;
            data_shift <= 8'h00;
            bit_cnt    <= 3'd0;
            sensor_d   <= 1'b0;
            tx         <= 1'b1; // UART-like idle level
            sleep      <= 1'b0;
        end else begin
            // Register sensor for rising-edge detection
            sensor_d <= sensor;

            case (state)
                ST_IDLE: begin
                    tx    <= 1'b1;
                    sleep <= 1'b0;
                    bit_cnt <= 3'd0;

                    // Start operation when sensor is triggered
                    if (sensor_rise) begin
                        state <= ST_COLLECT;
                    end
                end

                ST_COLLECT: begin
                    // Placeholder for collected sensor data
                    // In a real design, this could be replaced with actual sampled data.
                    data_shift <= 8'hA5;
                    tx         <= 1'b1;
                    sleep      <= 1'b0;
                    bit_cnt    <= 3'd0;

                    // Wait for transmit enable before sending data
                    if (tx_en) begin
                        state <= ST_TRANSMIT;
                    end
                end

                ST_TRANSMIT: begin
                    sleep <= 1'b0;

                    // Transmit one bit per clock, LSB first
                    tx         <= data_shift[0];
                    data_shift <= {1'b0, data_shift[7:1]};

                    if (bit_cnt == 3'd7) begin
                        bit_cnt <= 3'd0;
                        state   <= ST_SLEEP;
                    end else begin
                        bit_cnt <= bit_cnt + 3'd1;
                    end
                end

                ST_SLEEP: begin
                    tx    <= 1'b1;
                    sleep <= 1'b1;

                    // Wake up and process a new sensor event
                    if (sensor_rise) begin
                        sleep <= 1'b0;
                        state <= ST_COLLECT;
                    end
                end

                default: begin
                    state      <= ST_IDLE;
                    data_shift <= 8'h00;
                    bit_cnt    <= 3'd0;
                    tx         <= 1'b1;
                    sleep      <= 1'b0;
                end
            endcase
        end
    end

endmodule