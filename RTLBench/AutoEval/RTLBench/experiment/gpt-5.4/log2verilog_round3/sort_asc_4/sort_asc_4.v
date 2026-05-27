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

    // Temporary registers used by the combinational sorting network.
    reg [3:0] t0, t1, t2, t3;
    reg [3:0] tmp;

    always @* begin
        // Initialize temporaries with input values.
        t0 = a;
        t1 = b;
        t2 = c;
        t3 = d;
        tmp = 4'b0000;

        // Sorting network for 4 values in ascending order.
        // Step 1: sort pairs (t0,t1) and (t2,t3)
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

        // Step 2: move smaller values toward the left
        // and larger values toward the right.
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

        // Step 3: finalize middle two elements.
        if (t1 > t2) begin
            tmp = t1;
            t1  = t2;
            t2  = tmp;
        end

        // Sorted outputs: ra <= rb <= rc <= rd
        ra = t0;
        rb = t1;
        rc = t2;
        rd = t3;
    end

endmodule