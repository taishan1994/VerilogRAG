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

    // State encoding for sequence detector "101"
    parameter [1:0] S0   = 2'b00; // No relevant bits matched
    parameter [1:0] S1   = 2'b01; // Last sampled bit was 1
    parameter [1:0] S10  = 2'b10; // Last sampled bits were 10
    parameter [1:0] S101 = 2'b11; // Sequence 101 detected

    reg [1:0] current_state;
    reg [1:0] next_state;

    // Sequential state and output registers
    // out is generated as a one-clock pulse when the FSM enters S101.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_state <= S0;
            out           <= 1'b0;
        end else begin
            current_state <= next_state;
            out           <= (next_state == S101);
        end
    end

    // Combinational next-state logic
    // Overlapping sequence detection is supported.
    always @(*) begin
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
                // After detecting 101:
                // - a new '1' can start another possible match
                // - a '0' forms the partial pattern "10"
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