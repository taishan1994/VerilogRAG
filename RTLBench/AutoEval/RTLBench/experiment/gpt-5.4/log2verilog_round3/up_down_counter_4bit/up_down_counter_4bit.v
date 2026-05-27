module up_down_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    input        up_down,
    output reg [3:0] q
);

    // 4-bit up/down counter
    // rst     : active-high synchronous reset
    // en      : count enable
    // up_down : 1 = count up, 0 = count down
    // q       : 4-bit counter output
    //
    // Counting behavior:
    // - When rst is asserted, q is cleared to 4'b0000 on the next rising edge of clk.
    // - When en is asserted and up_down is 1, the counter increments.
    // - When en is asserted and up_down is 0, the counter decrements.
    // - When en is deasserted, the counter holds its current value.
    // - The 4-bit counter wraps around naturally on overflow/underflow.

    always @(posedge clk) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (en) begin
            if (up_down) begin
                q <= q + 4'b0001;
            end else begin
                q <= q - 4'b0001;
            end
        end
    end

endmodule