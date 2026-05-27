`timescale 1ns/1ps

module async_fsm_11 (
    input  wire in,
    output reg  out
);

    // ------------------------------------------------------------------------
    // Asynchronous sequence detector for "11"
    //
    // There is no clock in this design, so the detector is modeled as a
    // fundamental-mode asynchronous machine:
    //
    //   IDLE --(in=1)--> SEEN_1 --(small internal delay, still in=1)--> DETECTED
    //
    // A sustained high level is interpreted as two consecutive asynchronous
    // state advances. When the second advance occurs, 'out' generates a short
    // pulse to indicate detection of "11".
    //
    // Important behavior:
    //   * 'out' is a pulse, not a level that stays high while 'in' is high.
    //   * Only one pulse is generated for each continuous high interval.
    //   * Any low level on 'in' immediately returns the machine to IDLE.
    // ------------------------------------------------------------------------

    localparam [1:0]
        IDLE     = 2'b00,
        SEEN_1   = 2'b01,
        DETECTED = 2'b10;

    reg [1:0] state;

    initial begin
        state = IDLE;
        out   = 1'b0;
    end

    always @(in) begin
        // A low input asynchronously clears the detector.
        if (in == 1'b0) begin
            state = IDLE;
            out   = 1'b0;
        end
        else begin
            // Start detection only from the idle state so that a continuous
            // high level produces a single detection pulse.
            if (state == IDLE) begin
                state = SEEN_1;
                out   = 1'b0;

                // Second asynchronous step: if the input is still high after a
                // small internal propagation delay, declare that "11" has been
                // detected and emit a short pulse.
                #1;
                if ((in == 1'b1) && (state == SEEN_1)) begin
                    state = DETECTED;
                    out   = 1'b1;

                    // Make the detector output a pulse rather than a latched
                    // high level. After the pulse, remain in DETECTED until
                    // the input returns low.
                    #1;
                    if (state == DETECTED)
                        out = 1'b0;
                end
            end
            else begin
                // If already in SEEN_1/DETECTED and input remains high,
                // hold the current state and do not retrigger.
                out = 1'b0;
            end
        end
    end

endmodule