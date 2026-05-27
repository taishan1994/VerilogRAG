module lcm_8bit (
    input              clk,
    input              rst,
    input      [7:0]   a,
    input      [7:0]   b,
    output reg [15:0]  lcm_out
);

    // Combinational signals for GCD and product
    wire [7:0]  gcd_wire;
    wire [15:0] product_wire;

    assign product_wire = a * b;
    assign gcd_wire     = gcd_8bit(a, b);

    // Function to compute GCD using bounded subtractive Euclidean algorithm
    function [7:0] gcd_8bit;
        input [7:0] x_in;
        input [7:0] y_in;
        reg   [7:0] x;
        reg   [7:0] y;
        integer i;
        begin
            x = x_in;
            y = y_in;

            if (x == 8'd0)
                gcd_8bit = y;
            else if (y == 8'd0)
                gcd_8bit = x;
            else begin
                // Bounded loop for synthesizability
                for (i = 0; i < 255; i = i + 1) begin
                    if (x > y)
                        x = x - y;
                    else if (y > x)
                        y = y - x;
                end
                gcd_8bit = x;
            end
        end
    endfunction

    // Register the LCM result
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            lcm_out <= 16'd0;
        end else begin
            if ((a == 8'd0) || (b == 8'd0) || (gcd_wire == 8'd0))
                lcm_out <= 16'd0;
            else
                lcm_out <= product_wire / gcd_wire;
        end
    end

endmodule