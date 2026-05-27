module fixed_priority_arbiter_4 (
    input  [3:0] req,  // Request inputs
    output [3:0] gnt   // One-hot grant output
);

    // Fixed priority: req[3] highest priority, req[0] lowest priority
    assign gnt[3] = req[3];
    assign gnt[2] = req[2] & ~req[3];
    assign gnt[1] = req[1] & ~req[3] & ~req[2];
    assign gnt[0] = req[0] & ~req[3] & ~req[2] & ~req[1];

endmodule