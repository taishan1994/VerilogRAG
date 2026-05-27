module signed_divider_8bit (
    input  [7:0] a,   // 8-bit signed dividend
    input  [7:0] b,   // 8-bit signed divisor
    output reg [7:0] q, // 8-bit signed quotient
    output reg [7:0] r  // 8-bit signed remainder
);

    // Internal signed views of the inputs
    wire signed [7:0] a_s;
    wire signed [7:0] b_s;

    assign a_s = a;
    assign b_s = b;

    // Combinational signed divide/remainder logic
    always @* begin
        if (b_s == 8'sd0) begin
            // Define safe outputs for divide-by-zero
            q = 8'd0;
            r = 8'd0;
        end else begin
            q = a_s / b_s;
            r = a_s % b_s;
        end
    end

endmodule