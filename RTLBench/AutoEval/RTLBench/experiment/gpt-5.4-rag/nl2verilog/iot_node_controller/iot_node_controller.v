module iot_node_controller (
    input  wire clk,     // System clock
    input  wire rst,     // Active-high reset
    input  wire sensor,  // Sensor trigger input
    input  wire tx_en,   // Transmit enable
    output reg  tx,      // Transmit data output
    output reg  sleep    // Sleep mode indicator
);

    // State encoding
    localparam [1:0]
        ST_IDLE     = 2'b00,
        ST_COLLECT  = 2'b01,
        ST_TRANSMIT = 2'b10,
        ST_SLEEP    = 2'b11;

    reg [1:0] state;
    reg       data_reg;   // Latched sensor data to be transmitted

    // Sequential state machine
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state    <= ST_IDLE;
            data_reg <= 1'b0;
            tx       <= 1'b0;
            sleep    <= 1'b0;
        end else begin
            case (state)
                ST_IDLE: begin
                    tx    <= 1'b0;
                    sleep <= 1'b0;

                    // Start a new operation when sensor is triggered
                    if (sensor) begin
                        state <= ST_COLLECT;
                    end
                end

                ST_COLLECT: begin
                    tx    <= 1'b0;
                    sleep <= 1'b0;

                    // Collect sensor data
                    data_reg <= sensor;

                    // Wait for transmit enable before sending data
                    if (tx_en) begin
                        state <= ST_TRANSMIT;
                    end
                end

                ST_TRANSMIT: begin
                    sleep <= 1'b0;

                    // Transmit the collected data for one clock cycle
                    tx <= data_reg;

                    // After transmission, enter sleep mode
                    state <= ST_SLEEP;
                end

                ST_SLEEP: begin
                    tx    <= 1'b0;
                    sleep <= 1'b1;

                    // Wake up and handle a new sensor event
                    if (sensor) begin
                        sleep <= 1'b0;
                        state <= ST_COLLECT;
                    end
                end

                default: begin
                    state    <= ST_IDLE;
                    data_reg <= 1'b0;
                    tx       <= 1'b0;
                    sleep    <= 1'b0;
                end
            endcase
        end
    end

endmodule