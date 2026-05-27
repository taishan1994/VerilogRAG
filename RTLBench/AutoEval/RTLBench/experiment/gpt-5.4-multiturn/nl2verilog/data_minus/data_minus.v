module data_minus (
    input              clk,
    input              rst,
    input      [7:0]   a,
    input      [7:0]   b,
    output reg [7:0]   c
);

    // Calculate absolute difference between a and b
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            c <= 8'b0;
        end else begin
            if (a > b)
                c <= a - b;
            else
                c <= b - a;
        end
    end

endmodule