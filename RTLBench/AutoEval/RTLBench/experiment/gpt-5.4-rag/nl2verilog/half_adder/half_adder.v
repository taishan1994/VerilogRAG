module half_adder(
    a,
    b,
    s,
    c
);

input  a;
input  b;
output s;
output c;

// Combinational half adder logic
assign s = a ^ b;
assign c = a & b;

endmodule