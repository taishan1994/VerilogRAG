module and_clock_gating (
    input  clk,
    input  en,
    output gclk
);

    // Simple clock gating using an AND gate
    assign gclk = clk & en;

endmodule