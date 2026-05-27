module full_adder (
    input  wire a,
    input  wire b,
    input  wire cin,
    output wire s,
    output wire cout
);

    // Sum output
    assign s = a ^ b ^ cin;

    // Carry output
    assign cout = (a & b) | (a & cin) | (b & cin);

endmodule