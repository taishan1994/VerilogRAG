module binary_counter_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    output reg  [7:0] q
);

    // 8-bit binary counter with synchronous active-high reset
    always @(posedge clk) begin
        if (rst)
            q <= 8'b00000000;
        else if (en)
            q <= q + 8'b00000001;
    end

endmodule