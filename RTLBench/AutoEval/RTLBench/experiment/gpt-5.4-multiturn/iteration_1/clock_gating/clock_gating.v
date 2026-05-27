// Clock gating module
// Latches enable when clock is low to avoid glitches on gated clock output.

module clock_gating (
    input  wire clk,
    input  wire en,
    output wire gclk
);

    reg en_latched;

    // Capture enable only when clock is low
    always @(clk or en) begin
        if (!clk)
            en_latched = en;
    end

    // Generate gated clock
    assign gclk = clk & en_latched;

endmodule