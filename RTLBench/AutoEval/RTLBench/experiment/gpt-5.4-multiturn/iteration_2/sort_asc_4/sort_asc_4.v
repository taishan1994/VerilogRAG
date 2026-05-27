// 4-input ascending sorter
// Inputs : a, b, c, d (4-bit each)
// Outputs: ra, rb, rc, rd in ascending order
//
// The implementation below uses a simple combinational bubble-sort style
// sequence on local temporary registers. This is easy to read and handles
// all value combinations, including equal inputs.
//
// Guaranteed result:
//   ra <= rb <= rc <= rd

module sort_asc_4 (
    input  [3:0] a,
    input  [3:0] b,
    input  [3:0] c,
    input  [3:0] d,
    output reg [3:0] ra,
    output reg [3:0] rb,
    output reg [3:0] rc,
    output reg [3:0] rd
);

    reg [3:0] t0, t1, t2, t3;
    reg [3:0] tmp;

    always @* begin
        // Load inputs into temporary values
        t0 = a;
        t1 = b;
        t2 = c;
        t3 = d;

        // Pass 1
        if (t0 > t1) begin
            tmp = t0;
            t0  = t1;
            t1  = tmp;
        end

        if (t1 > t2) begin
            tmp = t1;
            t1  = t2;
            t2  = tmp;
        end

        if (t2 > t3) begin
            tmp = t2;
            t2  = t3;
            t3  = tmp;
        end

        // Pass 2
        if (t0 > t1) begin
            tmp = t0;
            t0  = t1;
            t1  = tmp;
        end

        if (t1 > t2) begin
            tmp = t1;
            t1  = t2;
            t2  = tmp;
        end

        // Pass 3
        if (t0 > t1) begin
            tmp = t0;
            t0  = t1;
            t1  = tmp;
        end

        // Drive sorted outputs
        ra = t0;
        rb = t1;
        rc = t2;
        rd = t3;
    end

endmodule