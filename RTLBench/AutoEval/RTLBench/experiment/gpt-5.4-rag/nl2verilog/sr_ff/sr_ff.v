module sr_ff (
    input  wire clk,
    input  wire rst,
    input  wire s,
    input  wire r,
    output reg  q
);

    // Synchronous SR flip-flop with synchronous active-high reset
    always @(posedge clk) begin
        if (rst) begin
            q <= 1'b0;
        end else begin
            // SR flip-flop behavior:
            // s=0, r=0 -> hold
            // s=0, r=1 -> reset
            // s=1, r=0 -> set
            // s=1, r=1 -> set (per implemented characteristic equation)
            q <= s | (~r & q);
        end
    end

endmodule