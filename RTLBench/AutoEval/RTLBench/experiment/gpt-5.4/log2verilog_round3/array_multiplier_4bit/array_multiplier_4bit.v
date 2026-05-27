module array_multiplier_4bit (
    input  wire [3:0] a,
    input  wire [3:0] b,
    output wire [7:0] p
);

    // Partial products
    wire [3:0] pp0;
    wire [3:0] pp1;
    wire [3:0] pp2;
    wire [3:0] pp3;

    // Shifted partial products
    wire [7:0] term0;
    wire [7:0] term1;
    wire [7:0] term2;
    wire [7:0] term3;

    // Generate partial products for each bit of input a
    assign pp0 = b & {4{a[0]}};
    assign pp1 = b & {4{a[1]}};
    assign pp2 = b & {4{a[2]}};
    assign pp3 = b & {4{a[3]}};

    // Align partial products according to bit position
    assign term0 = {4'b0000, pp0};
    assign term1 = {3'b000, pp1, 1'b0};
    assign term2 = {2'b00,  pp2, 2'b00};
    assign term3 = {1'b0,   pp3, 3'b000};

    // Sum all partial products to form the final 8-bit product
    assign p = term0 + term1 + term2 + term3;

endmodule