module or_gate (
    input  a,
    input  b,
    output y
);

    // 2-input OR gate
    assign y = a | b;

endmodule