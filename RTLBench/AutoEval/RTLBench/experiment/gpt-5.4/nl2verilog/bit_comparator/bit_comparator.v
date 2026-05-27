module bit_comparator (
    input  a,
    input  b,
    output gt,
    output eq,
    output lt
);

    // 1-bit comparator logic
    assign gt =  a & ~b;     // a > b
    assign eq = ~(a ^ b);    // a == b
    assign lt = ~a &  b;     // a < b

endmodule