module xnor_gate (
    input  wire a,
    input  wire b,
    output wire y
);

    // 2-input XNOR: output is high when inputs are equal
    assign y = ~(a ^ b);

endmodule