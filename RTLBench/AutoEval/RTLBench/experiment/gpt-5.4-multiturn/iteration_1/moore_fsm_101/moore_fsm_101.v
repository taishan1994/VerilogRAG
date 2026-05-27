module moore_fsm_101 (
    input  wire clk,
    input  wire rst,
    input  wire in,
    output reg  out
);

    // State encoding
    // S0 : no relevant bits seen
    // S1 : last matched bit sequence is "1"
    // S2 : last matched bit sequence is "10"
    localparam [1:0]
        S0 = 2'b00,
        S1 = 2'b01,
        S2 = 2'b10;

    reg [1:0] state, next_state;
    reg       out_next;

    // State register and registered output
    // Synchronous reset
    always @(posedge clk) begin
        if (rst) begin
            state <= S0;
            out   <= 1'b0;
        end else begin
            state <= next_state;
            out   <= out_next;
        end
    end

    // Next-state logic and output pulse generation
    // A one-clock pulse is generated when the input sequence "101" is observed.
    // Overlapping detection is supported, so "...10101..." produces two pulses.
    always @(*) begin
        // Default assignments
        next_state = state;
        out_next   = 1'b0;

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
                if (in) begin
                    next_state = S1;  // "101" detected, and this '1' can start a new match
                    out_next   = 1'b1;
                end else begin
                    next_state = S0;
                end
            end

            default: begin
                next_state = S0;
                out_next   = 1'b0;
            end
        endcase
    end

endmodule