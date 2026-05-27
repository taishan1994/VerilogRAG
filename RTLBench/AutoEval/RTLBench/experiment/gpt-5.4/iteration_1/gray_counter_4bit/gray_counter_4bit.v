module gray_counter_4bit (
    input        clk,
    input        rst,
    input        en,
    output reg [3:0] q
);

    // Internal 4-bit binary counter state
    reg [3:0] count;

    // 4-bit Gray code counter
    // - Asynchronous active-high reset
    // - When enabled, output the Gray code corresponding to the current
    //   binary count, then advance the binary count for the next cycle
    // - When disabled, hold the current Gray code output and count state
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 4'b0000;
            q     <= 4'b0000;
        end else if (en) begin
            q     <= count ^ (count >> 1);
            count <= count + 4'b0001;
        end else begin
            count <= count;
            q     <= q;
        end
    end

endmodule