module or_gate_32bit (
    y,
    a,
    b
);

    // Output
    output [31:0] y;

    // Inputs
    input  [31:0] a;
    input  [31:0] b;

    // Bitwise 32-bit OR implementation
    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : or_gate_gen
            or (y[i], a[i], b[i]);
        end
    endgenerate

endmodule