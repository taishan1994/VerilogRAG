module and_gate_4input (
    input  wire a,
    input  wire b,
    input  wire c,
    input  wire d,
    output wire y
);

    // 4-input AND logic
    assign y = a & b & c & d;

endmodule