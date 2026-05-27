module async_fsm_11 (
    input  wire in,
    output reg  out
);

    // Asynchronous latch-based FSM
    // state = 1'b0 : no previous '1' seen
    // state = 1'b1 : previous '1' seen
    reg state;

    always @(in or state) begin
        // Default output
        out = 1'b0;

        case (state)
            1'b0: begin
                // First '1' observed: move to armed state
                if (in) begin
                    state = 1'b1;
                end
                // else: hold state via inferred latch
            end

            1'b1: begin
                if (!in) begin
                    // Any '0' breaks the "11" sequence
                    state = 1'b0;
                end else begin
                    // Input is '1' while previous state already saw a '1'
                    out = 1'b1;
                    // state holds via inferred latch
                end
            end

            default: begin
                state = 1'b0;
                out   = 1'b0;
            end
        endcase
    end

endmodule