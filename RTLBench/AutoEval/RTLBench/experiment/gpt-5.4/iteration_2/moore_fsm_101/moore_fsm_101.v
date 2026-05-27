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

    // State encoding for Moore sequence detector "101"
    parameter S0   = 2'b00; // No relevant match
    parameter S1   = 2'b01; // Last bit matched: 1
    parameter S10  = 2'b10; // Last bits matched: 10
    parameter S101 = 2'b11; // Sequence 101 detected

    reg [1:0] current_state;
    reg [1:0] next_state;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            current_state <= S0;
        else
            current_state <= next_state;
    end

    // Next-state logic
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
                // Overlapping sequence support:
                // After detecting 101, input 1 keeps a possible new start,
                // input 0 means the trailing bits can form "10".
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

    // Moore output logic:
    // Output depends only on the current state.
    always @(*) begin
        case (current_state)
            S101:   out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule