module half_adder (
    input  wire a,
    input  wire b,
    output wire s,
    output wire c
);

    // Half adder logic
    assign s = a ^ b;  // Sum
    assign c = a & b;  // Carry

endmodule