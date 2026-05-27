module not_gate (
    input  wire a,
    output wire y
);

    // 1-bit NOT gate
    assign y = ~a;

endmodule