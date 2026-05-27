module and_clock_gating (
    input  clk,   // Input clock
    input  en,    // Clock enable
    output gclk   // Gated clock output
);

    // Simple AND-based clock gating
    assign gclk = clk & en;

endmodule