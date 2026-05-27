module fixed_priority_arbiter_4 (
    input  [3:0] req,
    output [3:0] gnt
);

    // Fixed-priority arbitration:
    // Highest priority: req[3]
    // Lowest  priority: req[0]
    assign gnt[3] = req[3];
    assign gnt[2] = ~req[3] & req[2];
    assign gnt[1] = ~req[3] & ~req[2] & req[1];
    assign gnt[0] = ~req[3] & ~req[2] & ~req[1] & req[0];

endmodule