`timescale 1ns/1ps

module async_fsm_11 (
    input  wire in,
    output wire out
);

    //-------------------------------------------------------------------------
    // Asynchronous "11" detector
    //
    // There is no clock in this design, so the detector is modeled as a small
    // asynchronous delay chain. A sustained logic '1' on the input propagates
    // through successive stages:
    //
    //   in  -> d1 -> d2 -> d3
    //
    // The output is asserted only during the interval when the second stage has
    // gone high but the third stage has not yet gone high. This creates a short
    // pulse that represents detection of the sequence "11".
    //
    // Behavior:
    //   - A stable high level on 'in' produces a short high pulse on 'out'
    //     after propagation through two asynchronous stages.
    //   - 'out' does not remain high indefinitely while 'in' stays high.
    //   - Rapid input changes are naturally filtered by the delayed continuous
    //     assignments used here for simulation modeling.
    //
    // Note:
    //   The delays are intended only for asynchronous behavioral simulation.
    //-------------------------------------------------------------------------

    wire d1;
    wire d2;
    wire d3;

    assign #1 d1 = in;
    assign #1 d2 = d1;
    assign #1 d3 = d2;

    // One-shot pulse indicating detection of "11".
    assign out = d2 & ~d3;

endmodule