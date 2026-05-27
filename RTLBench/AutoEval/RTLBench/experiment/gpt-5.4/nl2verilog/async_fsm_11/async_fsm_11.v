module async_fsm_11 (
    input  wire in,
    output reg  out
);

    // State encoding
    parameter [1:0] S0 = 2'b00,  // No valid '1' seen yet
                    S1 = 2'b01,  // One '1' seen
                    S2 = 2'b10;  // Sequence "11" detected

    reg [1:0] state;

    // Asynchronous state machine:
    // - On a falling edge of 'in', return to idle.
    // - On a rising edge of 'in', advance the detector state.
    //
    // Note:
    // With no clock input available, the input itself is used to
    // trigger state transitions asynchronously.
    always @(posedge in or negedge in) begin
        if (!in) begin
            state <= S0;
            out   <= 1'b0;
        end else begin
            case (state)
                S0: begin
                    state <= S1;
                    out   <= 1'b0;
                end

                S1: begin
                    state <= S2;
                    out   <= 1'b1;
                end

                S2: begin
                    state <= S2;
                    out   <= 1'b1;
                end

                default: begin
                    state <= S0;
                    out   <= 1'b0;
                end
            endcase
        end
    end

endmodule