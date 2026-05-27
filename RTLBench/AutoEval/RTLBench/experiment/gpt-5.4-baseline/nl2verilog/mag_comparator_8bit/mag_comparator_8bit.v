// 8-bit magnitude comparator
// Outputs:
//   gt = 1 when a > b
//   eq = 1 when a == b
//   lt = 1 when a < b

module mag_comparator_8bit (
    input  [7:0] a,
    input  [7:0] b,
    output       gt,
    output       eq,
    output       lt
);

    assign gt = (a > b);
    assign eq = (a == b);
    assign lt = (a < b);

endmodule