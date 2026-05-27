// 1-bit comparator
// Outputs:
//   gt = 3'b111 when a > b, else 3'b000
//   eq = 3'b111 when a == b, else 3'b000
//   lt = 3'b111 when a < b, else 3'b000

module bit_comparator (
    input  wire       a,
    input  wire       b,
    output wire [2:0] gt,
    output wire [2:0] eq,
    output wire [2:0] lt
);

    // Replicate the 1-bit comparison result to 3 bits
    assign gt = {3{ a & ~b }};
    assign eq = {3{~(a ^ b)}};
    assign lt = {3{~a &  b }};

endmodule