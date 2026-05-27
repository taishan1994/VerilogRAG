module endian_conver (
    clk,
    rst,
    a,
    b,
    c,
    d
);

input        clk;
input        rst;
input  [3:0] a;
input  [3:0] b;
output [3:0] c;
output [3:0] d;

reg    [3:0] c;
reg    [3:0] d;

// Endianness conversion:
// Treat {a, b} as an 8-bit input word and swap the 4-bit halves,
// so the output becomes {c, d} = {b, a}.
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