module div1_5 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // --------------------------------------------------------------------
    // Divide-by-1.5 clock generator
    //
    // Target:
    //   Fout = Fin / 1.5 = (2/3) * Fin
    //
    // Implementation idea:
    //   A modulo-3 counter is advanced on each rising edge of clk.
    //   For each counter state, clk_out is formed from either:
    //     - ~clk
    //     -  clk
    //     - constant 1
    //
    //   With the state sequence 0 -> 1 -> 2 -> 0 ...,
    //   the output half-cycle pattern becomes:
    //
    //     cnt=0 : 0,1   (~clk)
    //     cnt=1 : 1,0   ( clk)
    //     cnt=2 : 1,1   (constant 1)
    //
    //   Repeating pattern:
    //     0,1,1,0,1,1,...
    //
    //   This produces an output period of 3 input half-cycles,
    //   which is 1.5 * Tclk.
    //
    // Reset behavior:
    //   - rst asynchronously clears the counter.
    //   - clk_out is forced low while rst is asserted.
    // --------------------------------------------------------------------

    reg [1:0] cnt;

    // Modulo-3 counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 2'd0;
        end else begin
            if (cnt == 2'd2)
                cnt <= 2'd0;
            else
                cnt <= cnt + 2'd1;
        end
    end

    // Clock shaping
    assign clk_out = rst ? 1'b0 :
                     (cnt == 2'd0) ? ~clk  :
                     (cnt == 2'd1) ?  clk  :
                                      1'b1;

endmodule