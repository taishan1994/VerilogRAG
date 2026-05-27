module moore_fsm_101 (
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
    parameter S0   = 2'b00; // Idle state
    parameter S1   = 2'b01; // Detected '1'
    parameter S10  = 2'b10; // Detected '10'
    parameter S101 = 2'b11; // Detected '101' -> output asserted

    reg [1:0] current_state;
    reg [1:0] next_state;

    // Sequential logic: state register with asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            current_state <= S0;
        else
            current_state <= next_state;
    end

    // Combinational logic: next-state decoding
    always @(*) begin
        case (current_state)
            S0: begin
                if (in == 1'b1)
                    next_state = S1;
                else
                    next_state = S0;
            end

            S1: begin
                if (in == 1'b0)
                    next_state = S10;
                else
                    next_state = S1;
            end

            S10: begin
                if (in == 1'b1)
                    next_state = S101;
                else
                    next_state = S0;
            end

            S101: begin
                // Overlap supported:
                // previous sequence was 101, so:
                // input 1 -> possible new start of sequence
                // input 0 -> possible "10" prefix
                if (in == 1'b1)
                    next_state = S1;
                else
                    next_state = S10;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // Combinational logic: Moore output depends only on current state
    always @(*) begin
        case (current_state)
            S101:   out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule