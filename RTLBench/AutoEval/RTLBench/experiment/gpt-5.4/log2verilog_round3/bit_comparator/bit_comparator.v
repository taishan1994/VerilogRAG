module bit_comparator (
    input        a,
    input        b,
    output [2:0] gt,
    output [2:0] eq,
    output [2:0] lt
);

    // 1-bit comparator logic
    // Each output is a 3-bit bus, driven as 3'b111 when true and 3'b000 when false.
    assign gt = {3{ a & ~b}};      // a > b
    assign eq = {3{~(a ^ b)}};     // a == b
    assign lt = {3{~a &  b}};      // a < b

endmodule