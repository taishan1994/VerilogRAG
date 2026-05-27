module moore_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // Moore FSM to detect the sequence "101".
    //
    // State definition:
    //   S0 : no bits matched
    //   S1 : matched "1"
    //   S2 : matched "10"
    //   S3 : matched "101" (detect state)
    //
    // This implementation generates a one-cycle output pulse in S3.
    // After detection, the FSM restarts matching without using the
    // detected sequence for overlap through state S2.

    localparam [1:0]
        S0 = 2'b00,
        S1 = 2'b01,
        S2 = 2'b10,
        S3 = 2'b11;

    reg [1:0] state, next_state;

    // State register with synchronous reset
    always @(posedge clk) begin
        if (rst)
            state <= S0;
        else
            state <= next_state;
    end

    // Next-state logic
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
                    next_state = S3;
                else
                    next_state = S0;
            end

            S3: begin
                // Detection state.
                // Start searching for a new sequence after the detected "101".
                if (in)
                    next_state = S1;
                else
                    next_state = S0;
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // Moore output logic
    always @(*) begin
        case (state)
            S3:     out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule