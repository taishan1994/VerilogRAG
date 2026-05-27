module div1_5 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // --------------------------------------------------------------------
    // Divide-by-1.5 clock generator
    //
    // A divide-by-1.5 output can be created by using both edges of the
    // input clock. This implementation generates a repeating pattern over
    // three input half-cycles, so the output frequency is:
    //
    //     F(clk_out) = F(clk) / 1.5 = 2/3 * F(clk)
    //
    // Implementation:
    // - A modulo-3 counter runs on the positive edge of clk.
    // - c1 is updated on the positive edge.
    // - c2 is updated on the negative edge.
    // - clk_out is formed by combining the two edge-domain signals.
    //
    // This style is commonly used for fractional clock division in simple
    // RTL/testbench exercises.
    // --------------------------------------------------------------------

    reg [1:0] count;
    reg       c1;
    reg       c2;

    // Modulo-3 counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 2'd0;
        end else begin
            if (count == 2'd2)
                count <= 2'd0;
            else
                count <= count + 2'd1;
        end
    end

    // Positive-edge generated term
    // Uses the current counter state before it is updated.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c1 <= 1'b0;
        end else begin
            if ((count == 2'd0) || (count == 2'd2))
                c1 <= 1'b1;
            else
                c1 <= 1'b0;
        end
    end

    // Negative-edge generated term
    always @(negedge clk or posedge rst) begin
        if (rst) begin
            c2 <= 1'b0;
        end else begin
            if ((count == 2'd1) || (count == 2'd2))
                c2 <= 1'b1;
            else
                c2 <= 1'b0;
        end
    end

    // Final divided clock
    assign clk_out = c1 & c2;

endmodule