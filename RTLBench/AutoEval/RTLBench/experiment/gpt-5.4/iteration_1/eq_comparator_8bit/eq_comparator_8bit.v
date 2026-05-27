module eq_comparator_8bit (
    a,
    b,
    eq
);

input  [7:0] a;
input  [7:0] b;
output       eq;

// Assert eq when both 8-bit inputs are exactly equal
assign eq = (a == b);

endmodule