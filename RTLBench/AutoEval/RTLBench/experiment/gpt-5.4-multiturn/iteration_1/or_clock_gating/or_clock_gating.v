// OR gate based clock gating module
// gclk is asserted when either clk or en is high.

module or_clock_gating (
    input  wire clk,
    input  wire en,
    output wire gclk
);

    assign gclk = clk | en;

endmodule