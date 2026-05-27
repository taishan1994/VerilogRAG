module or_gate (
    input  wire a,
    input  wire b,
    output wire y
);

    // 2-input OR gate
    assign y = a | b;

endmodule