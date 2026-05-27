module full_adder (
    input  a,
    input  b,
    input  cin,
    output s,
    output cout
);

    // Full adder logic
    assign {cout, s} = a + b + cin;

endmodule