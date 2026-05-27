module up_down_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    input        up_down,
    output reg [3:0] q
);

    // 4-bit up/down counter
    // rst     : active-high reset
    // en      : count enable
    // up_down : 1 = count up, 0 = count down
    always @(posedge clk) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (en) begin
            if (up_down) begin
                q <= q + 4'b0001;
            end else begin
                q <= q - 4'b0001;
            end
        end else begin
            q <= q;
        end
    end

endmodule