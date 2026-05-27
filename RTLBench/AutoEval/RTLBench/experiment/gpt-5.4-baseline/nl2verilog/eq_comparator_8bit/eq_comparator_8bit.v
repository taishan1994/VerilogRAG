// 8-bit equality comparator
module eq_comparator_8bit (
    input  [7:0] a,
    input  [7:0] b,
    output       eq
);

    // Assert eq when both 8-bit inputs are identical
    assign eq = (a == b);

endmodule