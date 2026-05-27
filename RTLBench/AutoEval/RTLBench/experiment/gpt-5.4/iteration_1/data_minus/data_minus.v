module data_minus(
    input            clk,
    input            rst,
    input      [7:0] a,
    input      [7:0] b,
    output reg [7:0] c
);

    // Absolute difference calculator
    // When rst is asserted, clear output to 0.
    // Otherwise:
    //   if a > b, c = a - b
    //   if a <= b, c = b - a
    //
    // Note:
    // The output is implemented as combinational logic so it reflects
    // the current input values directly and matches the required behavior.
    // clk is kept as an input port to satisfy the interface requirement.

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