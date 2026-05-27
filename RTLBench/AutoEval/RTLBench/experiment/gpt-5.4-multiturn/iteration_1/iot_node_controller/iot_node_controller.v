module iot_node_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire tx_en,
    output reg  tx,
    output reg  sleep
);

    // Simple controller behavior:
    // - The node stays in sleep mode when idle.
    // - A rising edge on sensor creates a pending event.
    // - If transmission is enabled, the pending event is transmitted
    //   as a single-cycle tx pulse.
    // - After the transmit pulse, the node returns to sleep.

    localparam ST_SLEEP    = 1'b0;
    localparam ST_TRANSMIT = 1'b1;

    reg state;
    reg sensor_d;
    reg pending_event;

    wire sensor_rise;
    assign sensor_rise = sensor & ~sensor_d;

    // State and event tracking
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state         <= ST_SLEEP;
            sensor_d      <= 1'b0;
            pending_event <= 1'b0;
        end else begin
            // Register sensor for edge detection
            sensor_d <= sensor;

            // Latch a sensor event until it can be transmitted
            if (sensor_rise)
                pending_event <= 1'b1;

            case (state)
                ST_SLEEP: begin
                    // Transmit immediately when an event is pending
                    // and transmission is enabled.
                    if ((pending_event || sensor_rise) && tx_en) begin
                        state         <= ST_TRANSMIT;
                        pending_event <= 1'b0;
                    end
                end

                ST_TRANSMIT: begin
                    // One-clock transmit pulse, then return to sleep.
                    state <= ST_SLEEP;
                end

                default: begin
                    state         <= ST_SLEEP;
                    pending_event <= 1'b0;
                end
            endcase
        end
    end

    // Output logic
    always @(*) begin
        tx    = (state == ST_TRANSMIT);
        sleep = (state == ST_SLEEP);
    end

endmodule