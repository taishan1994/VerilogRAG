module or_clock_gating (
    input  clk,   // 1-bit clock input
    input  en,    // 1-bit enable input
    output gclk   // 1-bit gated clock output
);

    // OR-based clock gating
    assign gclk = clk | en;

endmodule