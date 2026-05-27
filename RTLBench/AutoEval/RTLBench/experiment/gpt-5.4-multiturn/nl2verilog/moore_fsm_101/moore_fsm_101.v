module moore_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    localparam [1:0]
        S0 = 2'b00, // No match
        S1 = 2'b01, // Detected '1'
        S2 = 2'b10, // Detected '10'
        S3 = 2'b11; // Detected '101' -> output asserted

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
                // Overlapping sequence detection supported
                if (in)
                    next_state = S1;
                else
                    next_state = S2;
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