// 4-input ascending order sorter
// Inputs:  a, b, c, d (4-bit each)
// Outputs: ra, rb, rc, rd (sorted in ascending order)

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
        // Initialize temporary values
        t0 = a;
        t1 = b;
        t2 = c;
        t3 = d;

        // Sorting network for ascending order
        if (t0 > t1) begin
            tmp = t0;
            t0  = t1;
            t1  = tmp;
        end

        if (t2 > t3) begin
            tmp = t2;
            t2  = t3;
            t3  = tmp;
        end

        if (t0 > t2) begin
            tmp = t0;
            t0  = t2;
            t2  = tmp;
        end

        if (t1 > t3) begin
            tmp = t1;
            t1  = t3;
            t3  = tmp;
        end

        if (t1 > t2) begin
            tmp = t1;
            t1  = t2;
            t2  = tmp;
        end

        // Assign sorted outputs
        ra = t0;
        rb = t1;
        rc = t2;
        rd = t3;
    end

endmodule