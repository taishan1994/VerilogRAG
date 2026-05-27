// 4-input ascending sorter
// Inputs : a, b, c, d (4-bit each)
// Outputs: ra, rb, rc, rd (ascending order)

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

    // Stage 1: sort pairs (a,b) and (c,d)
    wire [3:0] s1_ab_min;
    wire [3:0] s1_ab_max;
    wire [3:0] s1_cd_min;
    wire [3:0] s1_cd_max;

    assign s1_ab_min = (a <= b) ? a : b;
    assign s1_ab_max = (a <= b) ? b : a;
    assign s1_cd_min = (c <= d) ? c : d;
    assign s1_cd_max = (c <= d) ? d : c;

    // Stage 2: sort across the two pairs
    wire [3:0] s2_min;
    wire [3:0] s2_mid1;
    wire [3:0] s2_mid2;
    wire [3:0] s2_max;

    assign s2_min  = (s1_ab_min <= s1_cd_min) ? s1_ab_min : s1_cd_min;
    assign s2_mid1 = (s1_ab_min <= s1_cd_min) ? s1_cd_min : s1_ab_min;
    assign s2_mid2 = (s1_ab_max <= s1_cd_max) ? s1_ab_max : s1_cd_max;
    assign s2_max  = (s1_ab_max <= s1_cd_max) ? s1_cd_max : s1_ab_max;

    // Stage 3: sort the middle two values
    assign ra = s2_min;
    assign rb = (s2_mid1 <= s2_mid2) ? s2_mid1 : s2_mid2;
    assign rc = (s2_mid1 <= s2_mid2) ? s2_mid2 : s2_mid1;
    assign rd = s2_max;

endmodule