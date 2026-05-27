// Synchronous Moore FSM to detect sequence "110"
module sync_fsm_110 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    parameter [1:0]
        S0 = 2'b00, // No relevant sequence detected
        S1 = 2'b01, // Detected '1'
        S2 = 2'b10, // Detected '11'
        S3 = 2'b11; // Detected '110' (output state)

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
                    next_state = S2;
                else
                    next_state = S0;
            end

            S2: begin
                if (in)
                    next_state = S2; // Keep matching trailing "11"
                else
                    next_state = S3; // Sequence "110" detected
            end

            S3: begin
                if (in)
                    next_state = S1; // '1' may start a new sequence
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
            S3: out = 1'b1;
            default: out = 1'b0;
        endcase
    end

endmodule