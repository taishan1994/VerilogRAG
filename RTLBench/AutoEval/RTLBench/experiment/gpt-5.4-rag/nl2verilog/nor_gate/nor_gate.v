module nor_gate(
    input  a,
    input  b,
    output y
);

    // 2-input NOR gate
    nor (y, a, b);

endmodule