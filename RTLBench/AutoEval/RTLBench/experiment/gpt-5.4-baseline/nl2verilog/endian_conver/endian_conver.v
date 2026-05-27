module endian_conver (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] a,
    input  wire [3:0] b,
    output reg  [3:0] c,
    output reg  [3:0] d
);

    // Endianness conversion:
    // Treat {a, b} as an 8-bit input word and swap the 4-bit halves,
    // producing {c, d} = {b, a}.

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