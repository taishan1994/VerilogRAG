// Full Subtractor
// Computes: d = a - b - bin
module full_subtractor (
    input  wire a,
    input  wire b,
    input  wire bin,
    output wire d,
    output wire bout
);

    // Difference output
    assign d = a ^ b ^ bin;

    // Borrow output
    assign bout = (~a & b) | (~a & bin) | (b & bin);

endmodule