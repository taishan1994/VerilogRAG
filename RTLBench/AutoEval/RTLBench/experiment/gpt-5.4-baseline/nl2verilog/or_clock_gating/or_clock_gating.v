// OR gate clock gating module
module or_clock_gating (
    input  wire clk,
    input  wire en,
    output wire gclk
);

    // Gated clock generated using an OR gate
    assign gclk = clk | en;

endmodule