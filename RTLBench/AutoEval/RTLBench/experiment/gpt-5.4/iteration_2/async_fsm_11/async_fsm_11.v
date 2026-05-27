`timescale 1ns/1ps

module async_fsm_11 (
    input  wire in,
    output reg  out
);

    //-------------------------------------------------------------------------
    // Asynchronous detector for the sequence "11"
    //
    // With no clock available, the detector is modeled as two asynchronous
    // settling stages:
    //   stage1 = first '1' observed
    //   out    = second consecutive settled '1'
    //
    // Behavior:
    //   - When in goes high, stage1 goes high after a small delay.
    //   - If in remains high, out goes high after another small delay,
    //     indicating detection of "11".
    //   - When in goes low, both internal state and output return to 0.
    //
    // The small delays are for simulation of asynchronous propagation only.
    //-------------------------------------------------------------------------

    reg stage1;

    initial begin
        stage1 = 1'b0;
        out    = 1'b0;
    end

    // First asynchronous state: recognize the first '1'.
    always @(in) begin
        if (in)
            stage1 <= #1 1'b1;
        else
            stage1 <= #1 1'b0;
    end

    // Second asynchronous state / output: detect "11".
    always @(in or stage1) begin
        if (!in)
            out <= #1 1'b0;
        else if (stage1)
            out <= #1 1'b1;
        else
            out <= #1 1'b0;
    end

endmodule