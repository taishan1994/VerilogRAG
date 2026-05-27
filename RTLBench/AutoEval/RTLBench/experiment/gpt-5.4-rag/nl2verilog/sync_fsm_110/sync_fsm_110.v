module sync_fsm_110 (
    clk,
    rst,
    in,
    out
);

    input  clk;
    input  rst;
    input  in;
    output reg out;

    // State encoding for Moore FSM
    parameter S0   = 2'b00; // Idle, no match
    parameter S1   = 2'b01; // Detected "1"
    parameter S11  = 2'b10; // Detected "11"
    parameter S110 = 2'b11; // Detected "110" -> output asserted

    reg [1:0] current_state;
    reg [1:0] next_state;

    // Sequential logic: synchronous state update with synchronous reset
    always @(posedge clk) begin
        if (rst)
            current_state <= S0;
        else
            current_state <= next_state;
    end

    // Combinational logic: next-state decoding
    always @(current_state or in) begin
        case (current_state)
            S0: begin
                if (in == 1'b1)
                    next_state = S1;
                else
                    next_state = S0;
            end

            S1: begin
                if (in == 1'b1)
                    next_state = S11;
                else
                    next_state = S0;
            end

            S11: begin
                if (in == 1'b0)
                    next_state = S110;
                else
                    next_state = S11;
            end

            S110: begin
                // Overlapping sequence support
                // Previous sequence ended with '0'
                if (in == 1'b1)
                    next_state = S1;
                else
                    next_state = S0;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // Combinational logic: Moore output decoding
    always @(current_state) begin
        case (current_state)
            S110:    out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule