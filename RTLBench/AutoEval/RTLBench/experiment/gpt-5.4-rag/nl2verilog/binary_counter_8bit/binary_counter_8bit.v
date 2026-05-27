module binary_counter_8bit (
    input        clk,
    input        rst,
    input        en,
    output reg [7:0] q
);

    // 8-bit binary counter with active-high reset and enable
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 8'b00000000;
        else if (en)
            q <= q + 8'b00000001;
        else
            q <= q;
    end

endmodule