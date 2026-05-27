// Mealy FSM sequence detector for pattern "101"
// Module name: mealy_fsm_101
// - Detects input sequence 1-0-1
// - Overlapping detection is supported (e.g., "10101" produces two pulses)
// - Output pulse is generated on the clock edge when the final '1' is sampled

module mealy_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    parameter S0 = 2'b00;  // No useful history
    parameter S1 = 2'b01;  // Last sampled bit was '1'
    parameter S2 = 2'b10;  // Last sampled bits were "10"

    reg [1:0] state;
    reg [1:0] next_state;

    // State transition combinational logic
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
                    next_state = S1;  // "101" detected, keep trailing '1' for overlap
                else
                    next_state = S0;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // State register and Mealy output register
    // out is asserted when the current state is S2 ("10" seen)
    // and the current input is '1', completing "101".
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S0;
            out   <= 1'b0;
        end else begin
            state <= next_state;
            out   <= (state == S2) && (in == 1'b1);
        end
    end

endmodule