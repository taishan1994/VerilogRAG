module and_clock_gating (
    input  wire clk,
    input  wire en,
    output wire gclk
);

    // Simple AND-based clock gating
    assign gclk = clk & en;

endmodule