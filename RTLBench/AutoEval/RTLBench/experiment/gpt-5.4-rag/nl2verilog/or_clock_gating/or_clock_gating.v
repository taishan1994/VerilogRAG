module or_clock_gating (
    input  clk,
    input  en,
    output gclk
);

    // OR-gated clock output
    assign gclk = clk | en;

endmodule