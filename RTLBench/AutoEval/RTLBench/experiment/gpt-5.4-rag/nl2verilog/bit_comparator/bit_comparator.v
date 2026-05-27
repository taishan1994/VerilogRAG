module bit_comparator (
    input  a,
    input  b,
    output gt,
    output eq,
    output lt
);

    // gt is asserted when a > b
    assign gt = a & ~b;

    // eq is asserted when a == b
    assign eq = ~(a ^ b);

    // lt is asserted when a < b
    assign lt = ~a & b;

endmodule