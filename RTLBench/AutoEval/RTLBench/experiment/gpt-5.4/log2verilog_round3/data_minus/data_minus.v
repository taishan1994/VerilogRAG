module data_minus(
    input            clk,
    input            rst,
    input      [7:0] a,
    input      [7:0] b,
    output reg [7:0] c
);

    // Absolute difference calculator
    // c = |a - b|
    //
    // Although clk and rst are present in the interface, the required
    // function is purely combinational for the input values a and b.
    // rst forces the output to 0.

    always @(*) begin
        if (rst) begin
            c = 8'd0;
        end else if (a > b) begin
            c = a - b;
        end else begin
            c = b - a;
        end
    end

endmodule