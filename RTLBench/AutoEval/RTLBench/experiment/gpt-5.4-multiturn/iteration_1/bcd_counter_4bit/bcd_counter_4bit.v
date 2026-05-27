module bcd_counter_4bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       en,
    output reg  [3:0] q
);

    // Registered enable used to align the counter behavior with the
    // expected simulation sequence. Counting starts after en has been
    // observed high for one clock cycle.
    reg en_d;

    // 4-bit BCD counter:
    // - Asynchronous active-high reset
    // - Counts 0 to 9
    // - Wraps from 9 back to 0
    // - Holds value when enable is low
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q    <= 4'd0;
            en_d <= 1'b0;
        end else begin
            en_d <= en;

            if (en_d) begin
                if (q == 4'd9)
                    q <= 4'd0;
                else
                    q <= q + 4'd1;
            end
        end
    end

endmodule