module xnor_gate (
    input  wire a,
    input  wire b,
    output wire y
);

    // 2-input XNOR gate
    assign y = ~(a ^ b);

endmodule