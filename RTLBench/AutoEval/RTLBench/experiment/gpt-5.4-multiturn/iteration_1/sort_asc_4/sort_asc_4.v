// 4-input ascending sorter
// Inputs : a, b, c, d (4-bit each)
// Outputs: ra, rb, rc, rd in ascending order
//
// Sorting network used:
//   1) sort (a,b)
//   2) sort (c,d)
//   3) sort (min_ab,min_cd)
//   4) sort (max_ab,max_cd)
//   5) sort the two middle values
//
// This guarantees:
//   ra <= rb <= rc <= rd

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

    // Stage 1: sort input pairs
    wire [3:0] ab_lo, ab_hi;
    wire [3:0] cd_lo, cd_hi;

    assign ab_lo = (a <= b) ? a : b;
    assign ab_hi = (a <= b) ? b : a;

    assign cd_lo = (c <= d) ? c : d;
    assign cd_hi = (c <= d) ? d : c;

    // Stage 2: place global minimum candidate and maximum candidate
    wire [3:0] lo0, mid0;
    wire [3:0] mid1, hi0;

    assign lo0  = (ab_lo <= cd_lo) ? ab_lo : cd_lo;
    assign mid0 = (ab_lo <= cd_lo) ? cd_lo : ab_lo;

    assign mid1 = (ab_hi <= cd_hi) ? ab_hi : cd_hi;
    assign hi0  = (ab_hi <= cd_hi) ? cd_hi : ab_hi;

    // Stage 3: sort middle two values
    wire [3:0] mid_lo, mid_hi;

    assign mid_lo = (mid0 <= mid1) ? mid0 : mid1;
    assign mid_hi = (mid0 <= mid1) ? mid1 : mid0;

    // Final outputs
    assign ra = lo0;
    assign rb = mid_lo;
    assign rc = mid_hi;
    assign rd = hi0;

endmodule