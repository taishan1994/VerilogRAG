module div1_5 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // Mod-3 counter updated on the rising edge of the input clock.
    // The output pattern over input half-cycles is:
    //   1, 1, 0, 1, 1, 0, ...
    // which gives an output period of 1.5 * Tclk
    // (i.e., output frequency = input frequency / 1.5 = 2/3 * Fin).
    reg [1:0] cnt;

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

    // Combinational clock generation:
    // cnt = 0 -> output stays high for the full input clock cycle
    // cnt = 1 -> output follows ~clk
    // cnt = 2 -> output follows clk
    // This creates the repeating half-cycle sequence 110110...
    assign clk_out = rst ? 1'b0 :
                     (cnt == 2'd0) ? 1'b1 :
                     (cnt == 2'd1) ? ~clk  :
                                     clk;

endmodule