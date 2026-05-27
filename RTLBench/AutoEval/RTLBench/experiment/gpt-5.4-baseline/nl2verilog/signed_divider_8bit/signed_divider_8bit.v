module signed_divider_8bit (
    input  signed [7:0] a,
    input  signed [7:0] b,
    output reg signed [7:0] q,
    output reg signed [7:0] r
);

    // Combinational signed division and remainder
    // Divide-by-zero is handled by driving both outputs to 0.
    always @* begin
        if (b == 8'sd0) begin
            q = 8'sd0;
            r = 8'sd0;
        end else begin
            q = a / b;
            r = a % b;
        end
    end

endmodule