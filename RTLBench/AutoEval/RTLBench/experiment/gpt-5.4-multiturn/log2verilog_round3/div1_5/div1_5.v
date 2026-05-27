module div1_5 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // --------------------------------------------------------------------
    // Divide-by-1.5 clock generator
    //
    // Goal:
    //   clk_out frequency = (2/3) * clk frequency
    //
    // Method:
    //   Use a modulo-3 counter updated on each rising edge of clk.
    //   Depending on the counter state, select one of three waveforms:
    //
    //     cnt = 1 :  clk
    //     cnt = 2 :  1'b1
    //     cnt = 0 : ~clk
    //
    //   This creates a repeating half-cycle pattern with a period of
    //   3 input half-cycles, corresponding to a divide-by-1.5 function.
    //
    // Reset:
    //   - Asynchronous active-high reset.
    //   - clk_out is forced low while rst is asserted.
    //   - Counter is initialized so clk_out starts low immediately after
    //     reset release under normal simulation timing.
    // --------------------------------------------------------------------

    reg [1:0] cnt;

    // Modulo-3 counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 2'd1;
        end else begin
            if (cnt == 2'd2)
                cnt <= 2'd0;
            else
                cnt <= cnt + 2'd1;
        end
    end

    // Clock shaping logic
    assign clk_out = rst ? 1'b0 :
                     (cnt == 2'd1) ?  clk  :
                     (cnt == 2'd2) ? 1'b1 :
                                      ~clk;

endmodule