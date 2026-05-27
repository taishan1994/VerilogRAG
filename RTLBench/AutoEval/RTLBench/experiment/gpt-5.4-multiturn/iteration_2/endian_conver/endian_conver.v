module endian_conver (
    input            clk,
    input            rst,
    input      [3:0] a,
    input      [3:0] b,
    output reg [3:0] c,
    output reg [3:0] d
);

    // Endianness conversion for the 8-bit quantity formed by {a, b}:
    // swap the two 4-bit halves so the output becomes {c, d} = {b, a}.
    // The outputs are registered on the rising edge of clk.
    // Active-high reset clears the outputs to zero.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 4'b0000;
            d <= 4'b0000;
        end else begin
            c <= b;
            d <= a;
        end
    end

endmodule