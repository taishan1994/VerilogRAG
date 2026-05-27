module div3 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // Internal registers used to generate divide-by-3 clock
    reg q0;
    reg q1;
    reg q2;

    wire t1;

    // State generation for divide-by-3 sequence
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

    // Divided clock output
    assign clk_out = q1 | q2;

endmodule