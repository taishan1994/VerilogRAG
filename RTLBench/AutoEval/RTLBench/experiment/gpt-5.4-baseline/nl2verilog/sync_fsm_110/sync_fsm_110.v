module sync_fsm_110 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output wire out
);

    // State encoding for Moore FSM
    localparam [1:0]
        S0_IDLE   = 2'b00, // No match
        S1_1      = 2'b01, // Detected "1"
        S2_11     = 2'b10, // Detected "11"
        S3_110    = 2'b11; // Detected "110"

    reg [1:0] state;
    reg [1:0] next_state;

    // State register with synchronous active-high reset
    always @(posedge clk) begin
        if (rst)
            state <= S0_IDLE;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
        case (state)
            S0_IDLE: begin
                if (in)
                    next_state = S1_1;
                else
                    next_state = S0_IDLE;
            end

            S1_1: begin
                if (in)
                    next_state = S2_11;
                else
                    next_state = S0_IDLE;
            end

            S2_11: begin
                if (in)
                    next_state = S2_11;   // Keep the last two 1's as a valid prefix
                else
                    next_state = S3_110;  // Sequence "110" detected
            end

            S3_110: begin
                if (in)
                    next_state = S1_1;    // Start matching a new sequence
                else
                    next_state = S0_IDLE;
            end

            default: begin
                next_state = S0_IDLE;
            end
        endcase
    end

    // Moore output logic: asserted only in the detect state
    assign out = (state == S3_110);

endmodule