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

    // Generate a divide-by-3 clock pulse.
    // After reset is released, the counter sequence at each rising edge is:
    //   cycle 1: cnt = 1 -> clk_out = 0
    //   cycle 2: cnt = 2 -> clk_out = 0
    //   cycle 3: cnt = 0 -> clk_out = 1
    //   cycle 4: cnt = 1 -> clk_out = 0
    //   ...
    //
    // Therefore, clk_out repeats every 3 input clock cycles.
    // Keep clk_out low while reset is asserted.
    assign clk_out = (~rst) && (cnt == 2'd0);

endmodule