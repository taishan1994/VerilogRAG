module lcm_8bit (
    input              clk,
    input              rst,
    input      [7:0]   a,
    input      [7:0]   b,
    output reg [15:0]  lcm_out
);

    reg [7:0]  gcd_val;
    reg [15:0] lcm_next;
    reg [15:0] quotient;

    integer i;

    // Function to calculate GCD of two 8-bit unsigned numbers
    // using the subtraction-based Euclidean algorithm.
    function [7:0] gcd8;
        input [7:0] x_in;
        input [7:0] y_in;
        reg   [7:0] x;
        reg   [7:0] y;
        integer k;
        begin
            x = x_in;
            y = y_in;

            if (x == 8'd0)
                gcd8 = y;
            else if (y == 8'd0)
                gcd8 = x;
            else begin
                // Bounded loop for synthesis
                for (k = 0; k < 255; k = k + 1) begin
                    if (x == y) begin
                        x = x;
                        y = y;
                    end
                    else if (x > y)
                        x = x - y;
                    else
                        y = y - x;
                end
                gcd8 = x;
            end
        end
    endfunction

    // Combinational LCM calculation:
    // LCM(a,b) = (a / GCD(a,b)) * b, with LCM = 0 if either input is 0.
    always @(*) begin
        gcd_val  = gcd8(a, b);
        quotient = 16'd0;
        lcm_next = 16'd0;

        if ((a == 8'd0) || (b == 8'd0)) begin
            lcm_next = 16'd0;
        end
        else if (gcd_val != 8'd0) begin
            quotient = a / gcd_val;
            lcm_next = quotient * b;
        end
        else begin
            lcm_next = 16'd0;
        end
    end

    // Registered output with asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst)
            lcm_out <= 16'd0;
        else
            lcm_out <= lcm_next;
    end

endmodule