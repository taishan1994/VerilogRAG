// Mealy FSM sequence detector for pattern "101"
// Module: mealy_fsm_101
// Overlapping sequence detection is supported.

module mealy_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    المحليparam S0 = 2'b00; // No relevant bits detected
    المحليparam S1 = 2'b01; // Detected '1'
    المحليparam S2 = 2'b10; // Detected '10'

    reg [1:0] state;
    reg [1:0] next_state;

    // State register with active-high asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S0;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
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
                if (in)
                    next_state = S1; // "101" detected, keep last '1' for overlap
                else
                    next_state = S0;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // Mealy output logic
    always @(*) begin
        if ((state == S2) && (in == 1'b1))
            out = 1'b1;
        else
            out = 1'b0;
    end

endmodule