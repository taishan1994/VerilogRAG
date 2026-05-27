// Mealy FSM sequence detector for pattern "101"
// Module name: mealy_fsm_101
// - Detects input sequence 1-0-1
// - Mealy output: out asserts immediately when the final '1' arrives
// - Overlapping detection is supported (e.g., "10101" gives two detections)

module mealy_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    parameter S0 = 2'b00;  // No relevant bits detected
    parameter S1 = 2'b01;  // Last relevant bit is '1'
    parameter S2 = 2'b10;  // Last relevant bits are "10"

    reg [1:0] state;
    reg [1:0] next_state;

    // State register with active-high asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S0;
        else
            state <= next_state;
    end

    // Next-state combinational logic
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
                    next_state = S1;  // "101" detected; keep trailing '1' for overlap
                else
                    next_state = S0;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // Mealy output combinational logic
    // Assert output when current state indicates "10" has been seen
    // and current input is '1', completing the sequence "101".
    always @(*) begin
        if ((state == S2) && (in == 1'b1))
            out = 1'b1;
        else
            out = 1'b0;
    end

endmodule