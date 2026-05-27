module mealy_fsm_101 (
    input  clk,
    input  rst,
    input  in,
    output reg out
);

    // State encoding
    // S0: no relevant match
    // S1: last received bit(s) indicate "1"
    // S2: last received bits indicate "10"
    parameter [1:0] S0 = 2'b00,
                    S1 = 2'b01,
                    S2 = 2'b10;

    reg [1:0] state, next_state;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S0;
        else
            state <= next_state;
    end

    // Next-state logic and Mealy output logic
    // Output is asserted only when current state is S2 and input is 1,
    // which completes the sequence "101".
    // Overlapping detection is supported.
    always @(*) begin
        // Default assignments
        next_state = state;
        out        = 1'b0;

        case (state)
            S0: begin
                if (in)
                    next_state = S1;
                else
                    next_state = S0;
            end

            S1: begin
                if (in)
                    next_state = S1;
                else
                    next_state = S2;
            end

            S2: begin
                if (in) begin
                    next_state = S1;  // detected "101", keep trailing '1'
                    out        = 1'b1;
                end else begin
                    next_state = S0;
                end
            end

            default: begin
                next_state = S0;
                out        = 1'b0;
            end
        endcase
    end

endmodule