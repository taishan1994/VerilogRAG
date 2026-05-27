module clock_gating (
    input  wire clk,   // Input clock
    input  wire en,    // Clock enable
    output wire gclk   // Gated clock output
);

    // Latch the enable when clock is low to avoid glitches on the gated clock
    reg en_latched;

    always @(clk or en) begin
        if (!clk)
            en_latched = en;
    end

    // Generate gated clock
    assign gclk = clk & en_latched;

endmodule