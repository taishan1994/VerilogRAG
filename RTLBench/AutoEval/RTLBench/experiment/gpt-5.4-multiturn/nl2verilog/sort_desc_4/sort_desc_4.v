module sort_desc_4 (
    input  [3:0] a,
    input  [3:0] b,
    input  [3:0] c,
    input  [3:0] d,
    output [3:0] ra,
    output [3:0] rb,
    output [3:0] rc,
    output [3:0] rd
);

    // Stage 1: compare and swap (a, b) and (c, d)
    wire [3:0] s1_0, s1_1, s1_2, s1_3;
    assign s1_0 = (a >= b) ? a : b;
    assign s1_1 = (a >= b) ? b : a;
    assign s1_2 = (c >= d) ? c : d;
    assign s1_3 = (c >= d) ? d : c;

    // Stage 2: compare and swap (s1_0, s1_2) and (s1_1, s1_3)
    wire [3:0] s2_0, s2_1, s2_2, s2_3;
    assign s2_0 = (s1_0 >= s1_2) ? s1_0 : s1_2;
    assign s2_2 = (s1_0 >= s1_2) ? s1_2 : s1_0;
    assign s2_1 = (s1_1 >= s1_3) ? s1_1 : s1_3;
    assign s2_3 = (s1_1 >= s1_3) ? s1_3 : s1_1;

    // Stage 3: compare and swap middle pair (s2_1, s2_2)
    assign ra = s2_0;
    assign rb = (s2_1 >= s2_2) ? s2_1 : s2_2;
    assign rc = (s2_1 >= s2_2) ? s2_2 : s2_1;
    assign rd = s2_3;

endmodule