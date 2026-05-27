module mealy_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    localparam [1:0]
        S_IDLE = 2'b00, // No relevant bits seen
        S_1    = 2'b01, // Detected '1'
        S_10   = 2'b10; // Detected '10'

    reg [1:0] state, next_state;

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    // Next-state and Mealy output logic
    always @(*) begin
        // Default assignments
        next_state = state;
        out = 1'b0;

        case (state)
            S_IDLE: begin
                if (in)
                    next_state = S_1;
                else
                    next_state = S_IDLE;
            end

            S_1: begin
                if (in)
                    next_state = S_1;
                else
                    next_state = S_10;
            end

            S_10: begin
                if (in) begin
                    next_state = S_1;
                    out = 1'b1; // Sequence "101" detected
                end else begin
                    next_state = S_IDLE;
                end
            end

            default: begin
                next_state = S_IDLE;
                out = 1'b0;
            end
        endcase
    end

endmodule