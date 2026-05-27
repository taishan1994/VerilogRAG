module data_minus (
    input            clk,
    input            rst,
    input      [7:0] a,
    input      [7:0] b,
    output reg [7:0] c
);

    // Register the absolute difference between a and b.
    // Reset is active-low and clears the output to 0.
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            c <= 8'd0;
        end else begin
            if (a > b)
                c <= a - b;
            else
                c <= b - a;
        end
    end

endmodule