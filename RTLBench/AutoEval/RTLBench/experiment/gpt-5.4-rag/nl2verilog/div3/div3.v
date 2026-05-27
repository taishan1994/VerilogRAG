module div3 (
    input  clk,
    input  rst,
    output clk_out
);

    // Internal flip-flop signals
    reg q0;
    reg q1;
    reg q2;
    wire t1;

    // State generation logic
    assign t1 = ~q0 & ~q1;

    // Positive-edge triggered logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q0 <= 1'b0;
            q1 <= 1'b0;
        end else begin
            q0 <= t1;
            q1 <= q0;
        end
    end

    // Negative-edge triggered logic for improved output duty cycle
    always @(negedge clk or posedge rst) begin
        if (rst) begin
            q2 <= 1'b0;
        end else begin
            q2 <= q1;
        end
    end

    // Divide-by-3 clock output
    assign clk_out = q1 | q2;

endmodule