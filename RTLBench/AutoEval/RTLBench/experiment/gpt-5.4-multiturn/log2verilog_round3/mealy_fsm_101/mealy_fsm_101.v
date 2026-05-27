// Mealy FSM sequence detector for pattern "101"
// Module name: mealy_fsm_101
// - Detects input sequence 1-0-1
// - Supports overlapping detection (e.g., "10101" -> two detections)
// - Mealy output is combinational: out is high only when state indicates "10"
//   has been seen and current input is '1'

module mealy_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    parameter S0 = 2'b00;  // No relevant history
    parameter S1 = 2'b01;  // Last bit sampled was '1'
    parameter S2 = 2'b10;  // Last two bits sampled were "10"

    reg [1:0] state;
    reg [1:0] next_state;

    // Next-state logic and Mealy output logic
    always @(*) begin
        // Default assignments
        next_state = state;
        out = 1'b0;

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
                    next_state = S1;  // "101" detected; keep trailing '1' for overlap
                    out = 1'b1;       // Assert output only for this input/state condition
                end else begin
                    next_state = S0;
                end
            end

            default: begin
                next_state = S0;
                out = 1'b0;
            end
        endcase
    end

    // State register with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S0;
        else
            state <= next_state;
    end

endmodule