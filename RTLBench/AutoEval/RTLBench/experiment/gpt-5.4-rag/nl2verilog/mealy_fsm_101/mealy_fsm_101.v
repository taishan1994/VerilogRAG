module mealy_fsm_101 (
    input  clk,
    input  rst,
    input  in,
    output reg out
);

    // State encoding
    localparam [1:0]
        S0   = 2'b00,  // No relevant sequence detected
        S1   = 2'b01,  // Detected '1'
        S10  = 2'b10;  // Detected '10'

    reg [1:0] state, next_state;

    // State register with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S0;
        else
            state <= next_state;
    end

    // Next-state logic and Mealy output logic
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
                    next_state = S10;
            end

            S10: begin
                if (in) begin
                    next_state = S1;
                    out        = 1'b1; // Sequence "101" detected
                end else begin
                    next_state = S0;
                    out        = 1'b0;
                end
            end

            default: begin
                next_state = S0;
                out        = 1'b0;
            end
        endcase
    end

endmodule