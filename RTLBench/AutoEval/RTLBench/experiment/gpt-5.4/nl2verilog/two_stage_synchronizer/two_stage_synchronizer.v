module two_stage_synchronizer (
    input  clk,   // clock input
    input  rst,   // active-high asynchronous reset
    input  d,     // asynchronous data input
    output q      // synchronized data output
);

    // Internal flip-flop stages
    reg stage1_ff;
    reg stage2_ff;

    // Two-stage synchronizer
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            stage1_ff <= 1'b0;
            stage2_ff <= 1'b0;
        end else begin
            stage1_ff <= d;
            stage2_ff <= stage1_ff;
        end
    end

    // Synchronized output
    assign q = stage2_ff;

endmodule