module unsigned_divider_8bit (
    input  [7:0] a,
    input  [7:0] b,
    output reg [7:0] q,
    output reg [7:0] r
);

    // Combinational unsigned division
    // Division-by-zero handling:
    //   q = 8'h00
    //   r = a
    always @(*) begin
        if (b != 8'd0) begin
            q = a / b;
            r = a % b;
        end else begin
            q = 8'd0;
            r = a;
        end
    end

endmodule