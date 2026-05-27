module async_fsm_11 (
    input  wire in,
    output reg  out
);

    // Asynchronous sequence detector for "11"
    //
    // State encoding:
    //   S0 : idle, no '1' seen
    //   S1 : first '1' seen
    //   S2 : "11" detected
    //
    // Because this is an asynchronous FSM, the state can advance multiple times
    // while the input remains at the same logic level. For example, when 'in'
    // goes high and stays high:
    //   S0 -> S1 -> S2
    // After reaching S2, 'out' stays high as long as 'in' remains high.
    // Any '0' returns the machine to S0.

    localparam [1:0]
        S0 = 2'b00,
        S1 = 2'b01,
        S2 = 2'b10;

    reg [1:0] state = S0;

    always @(in or state) begin
        case (state)
            S0: begin
                if (in) begin
                    state = S1;
                    out   = 1'b0;
                end else begin
                    state = S0;
                    out   = 1'b0;
                end
            end

            S1: begin
                if (in) begin
                    state = S2;
                    out   = 1'b0;
                end else begin
                    state = S0;
                    out   = 1'b0;
                end
            end

            S2: begin
                if (in) begin
                    state = S2;
                    out   = 1'b1;
                end else begin
                    state = S0;
                    out   = 1'b0;
                end
            end

            default: begin
                state = S0;
                out   = 1'b0;
            end
        endcase
    end

endmodule