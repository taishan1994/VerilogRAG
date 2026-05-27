module iot_node_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire tx_en,
    output reg  tx,
    output reg  sleep
);

    //--------------------------------------------------------------------------
    // State encoding
    //--------------------------------------------------------------------------
    // ST_SLEEP    : Low-power default state. The node waits here for a sensor
    //               event and keeps sleep asserted.
    // ST_TRANSMIT : One-cycle transmit state. After transmission completes,
    //               the node returns to sleep.
    localparam ST_SLEEP    = 1'b0;
    localparam ST_TRANSMIT = 1'b1;

    reg state;
    reg next_state;

    // Latch a sensor request so a short sensor pulse is not lost while tx_en=0.
    reg pending_event;

    //--------------------------------------------------------------------------
    // Sequential logic
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state         <= ST_SLEEP;
            pending_event <= 1'b0;
        end else begin
            state <= next_state;

            // Capture any sensor event.
            if (sensor)
                pending_event <= 1'b1;
            // Clear the pending request once transmission starts.
            else if (state == ST_SLEEP && next_state == ST_TRANSMIT)
                pending_event <= 1'b0;
        end
    end

    //--------------------------------------------------------------------------
    // Next-state logic
    //--------------------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            ST_SLEEP: begin
                // Stay in sleep by default.
                // If a sensor event is present and transmission is enabled,
                // perform a transmit cycle.
                if ((sensor || pending_event) && tx_en)
                    next_state = ST_TRANSMIT;
                else
                    next_state = ST_SLEEP;
            end

            ST_TRANSMIT: begin
                // Transmission is modeled as a one-clock pulse.
                // After completion, return to sleep mode.
                next_state = ST_SLEEP;
            end

            default: begin
                next_state = ST_SLEEP;
            end
        endcase
    end

    //--------------------------------------------------------------------------
    // Output logic
    //--------------------------------------------------------------------------
    always @(*) begin
        tx    = 1'b0;
        sleep = 1'b1;

        case (state)
            ST_SLEEP: begin
                tx    = 1'b0;
                sleep = 1'b1;
            end

            ST_TRANSMIT: begin
                tx    = 1'b1;
                sleep = 1'b0;
            end

            default: begin
                tx    = 1'b0;
                sleep = 1'b1;
            end
        endcase
    end

endmodule