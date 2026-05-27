module clock_gating (
    input  clk,
    input  en,
    output gclk
);

    reg en_latched;

    // Latch the enable when clock is low to avoid glitches on gated clock
    always @(*) begin
        if (!clk)
            en_latched = en;
    end

    // Generate gated clock
    assign gclk = clk & en_latched;

endmodule