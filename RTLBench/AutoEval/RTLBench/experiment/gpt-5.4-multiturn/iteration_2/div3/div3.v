module div3 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // 2-bit modulo-3 counter:
    //   0 -> 1 -> 2 -> 0 -> ...
    reg [1:0] cnt;

    // Counter with asynchronous active-high reset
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

    // Generate a 1-clock-cycle pulse once every 3 input clocks.
    // Sequence after reset:
    //   cnt = 0 : clk_out = 0
    //   cnt = 1 : clk_out = 0
    //   cnt = 2 : clk_out = 1
    //
    // This gives rising edges every 3 input clock cycles, so the
    // output period is 3 * Tclk.
    assign clk_out = (cnt == 2'd2);

endmodule