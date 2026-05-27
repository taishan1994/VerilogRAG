module data_minus(
    input            clk,
    input            rst,
    input      [7:0] a,
    input      [7:0] b,
    output reg [7:0] c
);

    // Registered absolute difference calculator
    // - When rst is asserted, c is cleared to 0.
    // - On each rising edge of clk:
    //     if a > b, c <= a - b
    //     else      c <= b - a
    //
    // The output is registered because the interface includes clk/rst
    // and the simulation expects sequential behavior.

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 8'd0;
        end else begin
            if (a > b) begin
                c <= a - b;
            end else begin
                c <= b - a;
            end
        end
    end

endmodule