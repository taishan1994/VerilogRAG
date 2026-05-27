module xor_gate (
    input  a,
    input  b,
    output y
);

    // 2-input XOR gate
    assign y = a ^ b;

endmodule