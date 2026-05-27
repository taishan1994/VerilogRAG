module full_adder(
    input  a,
    input  b,
    input  cin,
    output s,
    output cout
);

    // Full adder combinational logic
    assign {cout, s} = a + b + cin;

endmodule