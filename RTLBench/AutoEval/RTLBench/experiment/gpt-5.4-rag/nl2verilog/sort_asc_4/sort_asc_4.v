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

    // Internal variables for compare-and-swap sorting network
    reg [3:0] s1_0, s1_1, s1_2, s1_3;
    reg [3:0] s2_0, s2_1, s2_2, s2_3;

    always @(*) begin
        // Stage 1: sort pairs (a,b) and (c,d)
        if (a <= b) begin
            s1_0 = a;
            s1_1 = b;
        end
        else begin
            s1_0 = b;
            s1_1 = a;
        end

        if (c <= d) begin
            s1_2 = c;
            s1_3 = d;
        end
        else begin
            s1_2 = d;
            s1_3 = c;
        end

        // Stage 2: sort across the pairs
        if (s1_0 <= s1_2) begin
            s2_0 = s1_0;
            s2_2 = s1_2;
        end
        else begin
            s2_0 = s1_2;
            s2_2 = s1_0;
        end

        if (s1_1 <= s1_3) begin
            s2_1 = s1_1;
            s2_3 = s1_3;
        end
        else begin
            s2_1 = s1_3;
            s2_3 = s1_1;
        end

        // Stage 3: finalize middle two elements
        ra = s2_0;
        rd = s2_3;

        if (s2_1 <= s2_2) begin
            rb = s2_1;
            rc = s2_2;
        end
        else begin
            rb = s2_2;
            rc = s2_1;
        end
    end

endmodule