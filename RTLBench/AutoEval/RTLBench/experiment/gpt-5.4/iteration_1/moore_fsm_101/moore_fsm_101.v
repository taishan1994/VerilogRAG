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

    // Moore FSM state encoding
    parameter S0   = 2'b00; // No relevant bits seen
    parameter S1   = 2'b01; // Last matched bit: 1
    parameter S10  = 2'b10; // Last matched bits: 10
    parameter S101 = 2'b11; // Sequence 101 detected

    reg [1:0] current_state;
    reg [1:0] next_state;

    // State register and registered output
    // out is asserted for one clock when the FSM enters the detected state.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_state <= S0;
            out <= 1'b0;
        end else begin
            current_state <= next_state;
            out <= (next_state == S101);
        end
    end

    // Next-state logic
    always @(*) begin
        // Default assignment
        next_state = current_state;

        case (current_state)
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
                    next_state = S10;
            end

            S10: begin
                if (in)
                    next_state = S101;
                else
                    next_state = S0;
            end

            S101: begin
                // Overlapping detection support:
                // after detecting 101,
                // a new '1' can start a new match,
                // and a new '0' can preserve the "10" prefix.
                if (in)
                    next_state = S1;
                else
                    next_state = S10;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

endmodule