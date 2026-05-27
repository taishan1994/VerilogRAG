module fixed_priority_arbiter_4 (
    input  [3:0] req,  // Request inputs
    output reg [3:0] gnt   // Grant output
);

    // Fixed priority scheme:
    // Highest priority: req[3]
    // Then:             req[2]
    // Then:             req[1]
    // Lowest priority:  req[0]
    always @(*) begin
        gnt = 4'b0000;

        if (req[3])
            gnt = 4'b1000;
        else if (req[2])
            gnt = 4'b0100;
        else if (req[1])
            gnt = 4'b0010;
        else if (req[0])
            gnt = 4'b0001;
        else
            gnt = 4'b0000;
    end

endmodule