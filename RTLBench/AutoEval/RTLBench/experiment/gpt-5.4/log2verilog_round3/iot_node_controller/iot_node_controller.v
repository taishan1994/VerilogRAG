module iot_node_controller (
    input  wire clk,     // System clock
    input  wire rst,     // Active-high synchronous reset
    input  wire sensor,  // Sensor trigger input
    input  wire tx_en,   // Transmit enable
    output reg  tx,      // Transmit output
    output reg  sleep    // Sleep mode indicator
);

    // -------------------------------------------------------------------------
    // State encoding
    // -------------------------------------------------------------------------
    parameter [1:0] ST_IDLE     = 2'b00; // Waiting for a sensor event
    parameter [1:0] ST_COLLECT  = 2'b01; // Data collected, waiting to transmit
    parameter [1:0] ST_TRANSMIT = 2'b10; // One-cycle transmit pulse
    parameter [1:0] ST_SLEEP    = 2'b11; // Low-power sleep state

    // -------------------------------------------------------------------------
    // Internal state registers
    // -------------------------------------------------------------------------
    reg [1:0] state;
    reg [1:0] next_state;

    // -------------------------------------------------------------------------
    // State register
    // Synchronous active-high reset
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            state <= ST_IDLE;
        end else begin
            state <= next_state;
        end
    end

    // -------------------------------------------------------------------------
    // Next-state logic
    // Behavior:
    // 1. Wait for sensor trigger.
    // 2. When sensor is asserted, "collect data" and wait for tx_en.
    // 3. When tx_en is asserted, transmit for one clock cycle.
    // 4. After transmission, enter sleep mode.
    // 5. Stay asleep until a new sensor trigger wakes the controller.
    // -------------------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            ST_IDLE: begin
                if (sensor) begin
                    next_state = ST_COLLECT;
                end
            end

            ST_COLLECT: begin
                if (tx_en) begin
                    next_state = ST_TRANSMIT;
                end
            end

            ST_TRANSMIT: begin
                next_state = ST_SLEEP;
            end

            ST_SLEEP: begin
                if (sensor) begin
                    next_state = ST_COLLECT;
                end
            end

            default: begin
                next_state = ST_IDLE;
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // Output logic
    // tx    = 1 only during transmit state
    // sleep = 1 only during sleep state
    // -------------------------------------------------------------------------
    always @(*) begin
        tx    = 1'b0;
        sleep = 1'b0;

        case (state)
            ST_IDLE: begin
                tx    = 1'b0;
                sleep = 1'b0;
            end

            ST_COLLECT: begin
                tx    = 1'b0;
                sleep = 1'b0;
            end

            ST_TRANSMIT: begin
                tx    = 1'b1;
                sleep = 1'b0;
            end

            ST_SLEEP: begin
                tx    = 1'b0;
                sleep = 1'b1;
            end

            default: begin
                tx    = 1'b0;
                sleep = 1'b0;
            end
        endcase
    end

endmodule