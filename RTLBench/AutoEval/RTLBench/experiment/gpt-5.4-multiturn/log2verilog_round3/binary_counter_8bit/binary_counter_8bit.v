module binary_counter_8bit (
    input            clk,
    input            rst,
    input            en,
    output reg [7:0] q
);

    // 8-bit binary counter with synchronous active-high reset
    always @(posedge clk) begin
        if (rst)
            q <= 8'b0000_0000;
        else if (en)
            q <= q + 8'b0000_0001;
    end

endmodule