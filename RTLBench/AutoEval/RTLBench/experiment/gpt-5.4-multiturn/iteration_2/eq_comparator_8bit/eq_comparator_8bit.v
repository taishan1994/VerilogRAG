module eq_comparator_8bit (
    input  [7:0] a,
    input  [7:0] b,
    output       eq
);

    // Equality comparator: eq is high when a equals b
    assign eq = (a == b);

endmodule