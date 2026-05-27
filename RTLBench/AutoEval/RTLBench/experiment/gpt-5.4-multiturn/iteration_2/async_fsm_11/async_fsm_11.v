`timescale 1ns/1ps

module async_fsm_11 (
    input  wire in,
    output reg  out
);

    // Asynchronous sequence detector for "11"
    //
    // With no clock available, the detector is modeled as an asynchronous
    // two-step state progression:
    //
    //   S0 --in=1--> S1 --small propagation--> S2
    //
    // Once the input has remained high long enough to pass through the second
    // stage, the sequence "11" is considered detected and 'out' is asserted.
    // Any low level on 'in' immediately returns the machine to the idle state.

    localparam [1:0]
        S0 = 2'b00,  // idle
        S1 = 2'b01,  // first '1' observed
        S2 = 2'b10;  // "11" detected

    reg [1:0] state;

    initial begin
        state = S0;
        out   = 1'b0;
    end

    always @(in) begin
        if (in == 1'b0) begin
            // Any '0' clears the detector immediately.
            state = S0;
            out   = 1'b0;
        end else begin
            // First asynchronous step.
            state = S1;
            out   = 1'b0;

            // Second asynchronous step: after a small propagation delay,
            // the sustained high level is interpreted as the sequence "11".
            #1;
            if (in == 1'b1) begin
                state = S2;
                out   = 1'b1;
            end
        end
    end

endmodule