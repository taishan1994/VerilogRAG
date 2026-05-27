module async_fsm_11 (
    input  wire in,
    output reg  out
);

    //-------------------------------------------------------------------------
    // Asynchronous sequence detector for "11"
    //
    // Because no clock is available, the circuit is modeled as an asynchronous
    // FSM that moves through intermediate states while the input remains high:
    //
    //   in = 0 : return to idle state S0, out = 0
    //   in = 1 : S0 -> S1 -> S2
    //
    // Once S2 is reached, the sequence "11" has been detected and out is
    // asserted. If the input goes low, the machine returns to S0.
    //
    // Small propagation delays are included so the FSM can settle over time in
    // simulation, which matches asynchronous behavior more closely than trying
    // to advance multiple states only on input edges.
    //-------------------------------------------------------------------------

    localparam [1:0] S0 = 2'b00,  // Idle
                     S1 = 2'b01,  // First '1' recognized
                     S2 = 2'b10;  // "11" detected

    reg [1:0] state;

    // Initialize the asynchronous machine to the idle state.
    initial begin
        state = S0;
        out   = 1'b0;
    end

    // Asynchronous state/output update.
    // The block re-evaluates whenever the input or state changes, allowing the
    // machine to progress to its stable state without a clock.
    always @(in or state) begin
        case (state)
            S0: begin
                if (in) begin
                    state <= #1 S1;
                    out   <= #1 1'b0;
                end else begin
                    state <= #1 S0;
                    out   <= #1 1'b0;
                end
            end

            S1: begin
                if (in) begin
                    state <= #1 S2;
                    out   <= #1 1'b1;
                end else begin
                    state <= #1 S0;
                    out   <= #1 1'b0;
                end
            end

            S2: begin
                if (in) begin
                    state <= #1 S2;
                    out   <= #1 1'b1;
                end else begin
                    state <= #1 S0;
                    out   <= #1 1'b0;
                end
            end

            default: begin
                state <= #1 S0;
                out   <= #1 1'b0;
            end
        endcase
    end

endmodule