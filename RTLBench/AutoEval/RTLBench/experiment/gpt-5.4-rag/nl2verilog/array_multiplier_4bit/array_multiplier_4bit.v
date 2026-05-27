module array_multiplier_4bit(
    input  wire [3:0] a,
    input  wire [3:0] b,
    output wire [7:0] p
);

    // Partial products
    wire [3:0] pp0;
    wire [3:0] pp1;
    wire [3:0] pp2;
    wire [3:0] pp3;

    // Shifted partial product rows
    wire [7:0] row0;
    wire [7:0] row1;
    wire [7:0] row2;
    wire [7:0] row3;

    // Generate partial products for each bit of multiplier b
    assign pp0 = a & {4{b[0]}};
    assign pp1 = a & {4{b[1]}};
    assign pp2 = a & {4{b[2]}};
    assign pp3 = a & {4{b[3]}};

    // Align partial products according to bit position
    assign row0 = {4'b0000, pp0};
    assign row1 = {3'b000, pp1, 1'b0};
    assign row2 = {2'b00,  pp2, 2'b00};
    assign row3 = {1'b0,   pp3, 3'b000};

    // Sum all partial products to form the final 8-bit product
    assign p = row0 + row1 + row2 + row3;

endmodule