module nor_gate (
    input  wire a,
    input  wire b,
    output wire y
);

    // 2-input NOR gate
    assign y = ~(a | b);

endmodule