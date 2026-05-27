module moore_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    parameter [1:0]
        IDLE = 2'b00,  // No bits matched
        S1   = 2'b01,  // Detected '1'
        S10  = 2'b10,  // Detected '10'
        S101 = 2'b11;  // Detected '101'

    reg [1:0] state, next_state;

    // State register with active-high asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next-state logic
    always @(*) begin
        case (state)
            IDLE: begin
                if (in)
                    next_state = S1;
                else
                    next_state = IDLE;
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
                    next_state = IDLE;
            end

            S101: begin
                // Overlapping sequence support
                if (in)
                    next_state = S1;
                else
                    next_state = S10;
            end

            default: begin
                next_state = IDLE;
            end
        endcase
    end

    // Moore output logic
    always @(*) begin
        case (state)
            S101:   out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule