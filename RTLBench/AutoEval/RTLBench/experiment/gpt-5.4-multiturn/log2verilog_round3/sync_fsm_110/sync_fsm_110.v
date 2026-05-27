// Synchronous Moore FSM to detect sequence "110"
module sync_fsm_110 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    parameter [1:0]
        S0 = 2'b00, // Idle: no relevant bits matched
        S1 = 2'b01, // Matched "1"
        S2 = 2'b10, // Matched "11"
        S3 = 2'b11; // Matched "110" -> Moore output asserted

    // State registers
    // current_state is kept as the state register name for testbench visibility
    reg [1:0] current_state, next_state;

    // Sequential state update with synchronous reset
    always @(posedge clk) begin
        if (rst)
            current_state <= S0;
        else
            current_state <= next_state;
    end

    // Combinational next-state logic
    always @(*) begin
        case (current_state)
            S0: begin
                if (in)
                    next_state = S1;
                else
                    next_state = S0;
            end

            S1: begin
                if (in)
                    next_state = S2;
                else
                    next_state = S0;
            end

            S2: begin
                if (in)
                    next_state = S2; // Still have trailing "11"
                else
                    next_state = S3; // Detected sequence "110"
            end

            S3: begin
                if (in)
                    next_state = S1; // "1" can start a new detection
                else
                    next_state = S0;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // Moore output logic: output depends only on current state
    always @(*) begin
        case (current_state)
            S3: out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule