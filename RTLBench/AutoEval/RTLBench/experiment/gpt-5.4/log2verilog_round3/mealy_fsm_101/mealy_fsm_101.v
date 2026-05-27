module mealy_fsm_101 (
    input  clk,
    input  rst,
    input  in,
    output reg out
);

    // State encoding:
    // S0 : no useful bits matched
    // S1 : last bit was '1'
    // S2 : last two bits were "10"
    parameter [1:0] S0 = 2'b00,
                    S1 = 2'b01,
                    S2 = 2'b10;

    reg [1:0] state;

    // Mealy-type sequence detector for "101"
    // Overlapping sequences are supported.
    // Output is asserted for one clock when the current input completes "101".
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S0;
            out   <= 1'b0;
        end else begin
            case (state)
                S0: begin
                    if (in)
                        state <= S1;
                    else
                        state <= S0;
                    out <= 1'b0;
                end

                S1: begin
                    if (in)
                        state <= S1;   // still have trailing '1'
                    else
                        state <= S2;   // matched "10"
                    out <= 1'b0;
                end

                S2: begin
                    if (in) begin
                        state <= S1;   // matched "101", keep trailing '1' for overlap
                        out   <= 1'b1; // sequence detected
                    end else begin
                        state <= S0;
                        out   <= 1'b0;
                    end
                end

                default: begin
                    state <= S0;
                    out   <= 1'b0;
                end
            endcase
        end
    end

endmodule