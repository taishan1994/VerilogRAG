module sort_asc_4 (
    input  [3:0] a,
    input  [3:0] b,
    input  [3:0] c,
    input  [3:0] d,
    output [3:0] ra,
    output [3:0] rb,
    output [3:0] rc,
    output [3:0] rd
);

    // Internal wires for compare-swap stages
    wire [3:0] s1_min_ab, s1_max_ab;
    wire [3:0] s1_min_cd, s1_max_cd;

    wire [3:0] s2_min_0,  s2_max_0;
    wire [3:0] s2_min_1,  s2_max_1;

    wire [3:0] s3_min_mid, s3_max_mid;

    // Stage 1:
    // Sort pairs (a,b) and (c,d)
    assign s1_min_ab = (a <= b) ? a : b;
    assign s1_max_ab = (a <= b) ? b : a;

    assign s1_min_cd = (c <= d) ? c : d;
    assign s1_max_cd = (c <= d) ? d : c;

    // Stage 2:
    // Compare the smaller elements and the larger elements
    assign s2_min_0 = (s1_min_ab <= s1_min_cd) ? s1_min_ab : s1_min_cd;
    assign s2_max_0 = (s1_min_ab <= s1_min_cd) ? s1_min_cd : s1_min_ab;

    assign s2_min_1 = (s1_max_ab <= s1_max_cd) ? s1_max_ab : s1_max_cd;
    assign s2_max_1 = (s1_max_ab <= s1_max_cd) ? s1_max_cd : s1_max_ab;

    // Stage 3:
    // Final compare for middle two values
    assign s3_min_mid = (s2_max_0 <= s2_min_1) ? s2_max_0 : s2_min_1;
    assign s3_max_mid = (s2_max_0 <= s2_min_1) ? s2_min_1 : s2_max_0;

    // Final sorted outputs in ascending order
    assign ra = s2_min_0;
    assign rb = s3_min_mid;
    assign rc = s3_max_mid;
    assign rd = s2_max_1;

endmodule