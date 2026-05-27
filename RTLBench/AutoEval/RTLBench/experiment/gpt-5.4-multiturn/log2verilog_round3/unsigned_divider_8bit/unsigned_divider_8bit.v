module unsigned_divider_8bit (
    input  [7:0] a,
    input  [7:0] b,
    output reg [7:0] q,
    output reg [7:0] r
);

    // Combinational 8-bit unsigned divider
    // Normal operation:
    //   q = a / b
    //   r = a % b
    //
    // Division-by-zero handling (per expected simulation behavior):
    //   q = 8'hFF
    //   r = 8'hFF
    always @(*) begin
        if (b != 8'd0) begin
            q = a / b;
            r = a % b;
        end else begin
            q = 8'hFF;
            r = 8'hFF;
        end
    end

endmodule