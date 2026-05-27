module div1_5 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // ------------------------------------------------------------------------
    // Divide-by-1.5 clock generator
    //
    // A divide-by-1.5 function means:
    //   Fout = Fin / 1.5 = (2/3) * Fin
    //
    // To create this with a single input clock, a modulo-3 state machine is
    // used and the output is formed from the current state plus the clock
    // level. The generated output repeats every 3 input half-cycles.
    //
    // Output half-cycle pattern:
    //   0, 0, 1, 0, 0, 1, ...
    //
    // This corresponds to an output period of 1.5 * Tclk.
    //
    // Reset behavior:
    //   - Asserting rst clears the state counter.
    //   - clk_out is forced low during reset.
    // ------------------------------------------------------------------------

    reg [1:0] cnt;

    // Mod-3 counter updated on the rising edge of the input clock.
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

    // Clock shaping based on the current modulo-3 state.
    //
    // cnt = 0 : hold output low for one full input clock cycle
    // cnt = 1 : output follows clk
    // cnt = 2 : output follows ~clk
    //
    // Resulting half-cycle sequence:
    //   cnt=0 -> 0,0
    //   cnt=1 -> 1,0
    //   cnt=2 -> 0,1
    //
    // Repeating sequence seen at half-cycle boundaries:
    //   0,0,1,0,0,1,...
    assign clk_out = rst ? 1'b0 :
                     (cnt == 2'd0) ? 1'b0 :
                     (cnt == 2'd1) ?  clk :
                                     ~clk;

endmodule