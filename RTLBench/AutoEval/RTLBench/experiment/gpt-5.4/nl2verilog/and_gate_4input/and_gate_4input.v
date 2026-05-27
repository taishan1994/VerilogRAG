module and_gate_4input (
    input  a,
    input  b,
    input  c,
    input  d,
    output y
);

    // 4-input AND gate
    assign y = a & b & c & d;

endmodule