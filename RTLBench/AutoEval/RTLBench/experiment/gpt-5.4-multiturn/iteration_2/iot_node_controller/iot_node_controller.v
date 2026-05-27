module iot_node_controller (
    input  wire clk,
    input  wire rst,
    input  wire sensor,
    input  wire tx_en,
    output reg  tx,
    output reg  sleep
);

    // State encoding
    localparam ST_IDLE     = 2'b00;
    localparam ST_TRANSMIT = 2'b01;
    localparam ST_SLEEP    = 2'b10;

    reg [1:0] state, next_state;

    // Latches a sensor request until transmission is allowed.
    reg pending_event;

    //--------------------------------------------------------------------------
    // Sequential logic
    //--------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state         <= ST_IDLE;
            pending_event <= 1'b0;
        end else begin
            state <= next_state;

            // Capture a sensor request and hold it until transmission starts.
            if (sensor)
                pending_event <= 1'b1;
            else if (state == ST_IDLE && next_state == ST_TRANSMIT)
                pending_event <= 1'b0;
        end
    end

    //--------------------------------------------------------------------------
    // Next-state logic
    //--------------------------------------------------------------------------
    always @(*) begin
        next_state = state;

        case (state)
            ST_IDLE: begin
                // Stay awake/idle by default.
                // When a sensor event exists and transmission is enabled,
                // send data.
                if ((sensor || pending_event) && tx_en)
                    next_state = ST_TRANSMIT;
            end

            ST_TRANSMIT: begin
                // Generate a one-clock transmit pulse, then enter sleep mode.
                next_state = ST_SLEEP;
            end

            ST_SLEEP: begin
                // Remain in sleep until the sensor request is cleared.
                // This prevents continuous retransmission while sensor stays high.
                if (!sensor)
                    next_state = ST_IDLE;
            end

            default: begin
                next_state = ST_IDLE;
            end
        endcase
    end

    //--------------------------------------------------------------------------
    // Output logic
    //--------------------------------------------------------------------------
    always @(*) begin
        tx    = 1'b0;
        sleep = 1'b0;

        case (state)
            ST_TRANSMIT: tx    = 1'b1;
            ST_SLEEP:    sleep = 1'b1;
            default: begin
                tx    = 1'b0;
                sleep = 1'b0;
            end
        endcase
    end

endmodule