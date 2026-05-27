module async_fsm_11 (
    input  wire in,
    output reg  out
);

    //-------------------------------------------------------------------------
    // Asynchronous FSM for detecting the sequence "11"
    //
    // State encoding:
    //   0 : IDLE    -> no previous '1' has been stored
    //   1 : SEEN_1  -> a '1' has been observed
    //
    // Since no clock or reset is provided in the requirement, the state is
    // modeled as an asynchronous latch-based FSM.
    //-------------------------------------------------------------------------

    reg state;

    localparam IDLE   = 1'b0;
    localparam SEEN_1 = 1'b1;

    //-------------------------------------------------------------------------
    // Asynchronous state storage / transition logic
    // Latch behavior is inferred intentionally for asynchronous operation.
    //-------------------------------------------------------------------------
    always @(*) begin
        case (state)
            IDLE: begin
                if (in)
                    state = SEEN_1;
                // else: hold state
            end

            SEEN_1: begin
                if (!in)
                    state = IDLE;
                // else: hold state
            end

            default: begin
                state = IDLE;
            end
        endcase
    end

    //-------------------------------------------------------------------------
    // Output logic
    // Assert output when the FSM is in SEEN_1 and input remains high,
    // corresponding to detection of "11".
    //-------------------------------------------------------------------------
    always @(*) begin
        case (state)
            IDLE:   out = 1'b0;
            SEEN_1: out = in ? 1'b1 : 1'b0;
            default: out = 1'b0;
        endcase
    end

endmodule