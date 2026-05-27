module up_down_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    input        up_down,
    output reg [3:0] q
);

    // 4-bit up/down counter
    // rst     : active-high asynchronous reset
    // en      : count enable
    // up_down : 1 = count up, 0 = count down
    // q       : 4-bit counter output
    //
    // The counter wraps around naturally:
    //  - counting up from 4'b1111 goes to 4'b0000
    //  - counting down from 4'b0000 goes to 4'b1111
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (en) begin
            if (up_down) begin
                q <= q + 4'b0001;
            end else begin
                q <= q - 4'b0001;
            end
        end
        // When en is low, q holds its current value.
    end

endmodule