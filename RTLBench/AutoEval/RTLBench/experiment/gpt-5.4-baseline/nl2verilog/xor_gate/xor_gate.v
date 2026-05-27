module xor_gate (
    input  wire a,
    input  wire b,
    output wire y
);

    // 2-input XOR logic
    assign y = a ^ b;

endmodule