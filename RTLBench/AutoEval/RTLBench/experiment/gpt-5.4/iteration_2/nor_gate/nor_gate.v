module nor_gate(
    input  a,
    input  b,
    output y
);

    // 2-input NOR gate
    assign y = ~(a | b);

endmodule