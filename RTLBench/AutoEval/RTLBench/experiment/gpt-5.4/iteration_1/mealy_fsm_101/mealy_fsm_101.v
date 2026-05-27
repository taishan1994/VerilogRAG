module mealy_fsm_101 (
    input  clk,
    input  rst,
    input  in,
    output reg out
);

    // State encoding:
    // S0 : no relevant bits detected
    // S1 : detected '1'
    // S2 : detected "10"
    parameter [1:0] S0 = 2'b00,
                    S1 = 2'b01,
                    S2 = 2'b10;

    reg [1:0] state;

    // Mealy sequence detector for pattern "101"
    // Output is asserted for one clock cycle when the input bit
    // completes the sequence. Overlapping sequences are supported.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= S0;
            out   <= 1'b0;
        end else begin
            case (state)
                S0: begin
                    out <= 1'b0;
                    if (in)
                        state <= S1;
                    else
                        state <= S0;
                end

                S1: begin
                    out <= 1'b0;
                    if (in)
                        state <= S1;
                    else
                        state <= S2;
                end

                S2: begin
                    if (in) begin
                        // Sequence "101" detected
                        out   <= 1'b1;
                        state <= S1; // keep trailing '1' for overlap
                    end else begin
                        out   <= 1'b0;
                        state <= S0;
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