// 2-input OR gate
module or_gate (
    input  wire a,
    input  wire b,
    output wire y
);

    assign y = a | b;

endmodule