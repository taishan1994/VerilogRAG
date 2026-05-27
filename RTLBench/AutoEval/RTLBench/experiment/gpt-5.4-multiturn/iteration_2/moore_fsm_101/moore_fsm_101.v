module moore_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // Moore FSM for detecting the input sequence "101".
    //
    // State meaning:
    //   S0 : no relevant bits matched
    //   S1 : last matched bits are "1"
    //   S2 : last matched bits are "10"
    //   S3 : sequence "101" detected
    //
    // Because this is a Moore machine, the output depends only on the
    // current state. Therefore, out is asserted only while the FSM is
    // in S3, which occurs one clock after the final '1' of the sequence
    // is sampled.
    //
    // Overlapping sequences are supported.
    // Example: input "...10101..." generates two detections.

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
                    next_state = S1;  // Still have a possible leading '1'
                else
                    next_state = S2;  // Matched "10"
            end

            S2: begin
                if (in)
                    next_state = S3;  // Matched "101"
                else
                    next_state = S0;
            end

            S3: begin
                // Sequence "101" has been detected.
                // Preserve overlap information for the next detection.
                if (in)
                    next_state = S1;  // Suffix "1" can start a new match
                else
                    next_state = S2;  // "10" is a valid partial match
            end

            default: begin
                next_state = S0;
            end
        endcase
    end

    // Moore output logic: asserted only in the detect state
    always @(*) begin
        case (state)
            S3:     out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule