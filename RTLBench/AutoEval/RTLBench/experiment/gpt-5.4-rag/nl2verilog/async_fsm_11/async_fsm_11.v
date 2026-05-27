module async_fsm_11 (
    in,
    out
);

    input  in;
    output reg out;

    // State encoding
    parameter S0 = 1'b0;  // No previous '1' detected
    parameter S1 = 1'b1;  // Previous input was '1'

    reg current_state;

    // Optional power-up initialization for simulation / FPGA flows.
    // Remove if not supported by the target synthesis flow.
    initial begin
        current_state = S0;
        out           = 1'b0;
    end

    // Asynchronous state transition and output logic
    // This FSM updates state whenever the input changes.
    always @(in) begin
        case (current_state)
            S0: begin
                if (in == 1'b1) begin
                    current_state = S1;
                    out           = 1'b0;
                end
                else begin
                    current_state = S0;
                    out           = 1'b0;
                end
            end

            S1: begin
                if (in == 1'b1) begin
                    current_state = S1;
                    out           = 1'b1; // Sequence "11" detected
                end
                else begin
                    current_state = S0;
                    out           = 1'b0;
                end
            end

            default: begin
                current_state = S0;
                out           = 1'b0;
            end
        endcase
    end

endmodule