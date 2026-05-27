// 1-bit comparator
// Outputs:
//   gt = 1 when a > b
//   eq = 1 when a == b
//   lt = 1 when a < b

module bit_comparator (
    input  wire a,
    input  wire b,
    output wire gt,
    output wire eq,
    output wire lt
);

    assign gt =  a & ~b;
    assign eq = ~(a ^ b);
    assign lt = ~a &  b;

endmodule