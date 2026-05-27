module sort_desc_4 (
    input  [3:0] a,
    input  [3:0] b,
    input  [3:0] c,
    input  [3:0] d,
    output reg [3:0] ra,
    output reg [3:0] rb,
    output reg [3:0] rc,
    output reg [3:0] rd
);

    // Temporary registers used for combinational sorting
    reg [3:0] t0, t1, t2, t3;
    reg [3:0] tmp;

    // Combinational descending sort:
    // ra >= rb >= rc >= rd
    always @(*) begin
        // Initialize with input values
        t0 = a;
        t1 = b;
        t2 = c;
        t3 = d;

        // Bubble-sort style compare-and-swap network for 4 elements
        if (t0 < t1) begin
            tmp = t0;
            t0  = t1;
            t1  = tmp;
        end

        if (t1 < t2) begin
            tmp = t1;
            t1  = t2;
            t2  = tmp;
        end

        if (t2 < t3) begin
            tmp = t2;
            t2  = t3;
            t3  = tmp;
        end

        if (t0 < t1) begin
            tmp = t0;
            t0  = t1;
            t1  = tmp;
        end

        if (t1 < t2) begin
            tmp = t1;
            t1  = t2;
            t2  = tmp;
        end

        if (t0 < t1) begin
            tmp = t0;
            t0  = t1;
            t1  = tmp;
        end

        // Assign sorted outputs
        ra = t0;
        rb = t1;
        rc = t2;
        rd = t3;
    end

endmodule