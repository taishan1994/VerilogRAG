module lcm_8bit (
    input              clk,
    input              rst,
    input      [7:0]   a,
    input      [7:0]   b,
    output reg [15:0]  lcm_out
);

    reg [7:0]  gcd_calc;
    reg [15:0] lcm_calc;
    integer    i;

    // Combinational calculation of GCD and LCM
    always @* begin
        gcd_calc = 8'd0;
        lcm_calc = 16'd0;

        // By definition here, if either input is zero, LCM is zero
        if ((a == 8'd0) || (b == 8'd0)) begin
            gcd_calc = 8'd0;
            lcm_calc = 16'd0;
        end else begin
            gcd_calc = 8'd1;

            // Find greatest common divisor by checking all possible divisors
            for (i = 1; i <= 255; i = i + 1) begin
                if (((a % i) == 0) && ((b % i) == 0)) begin
                    gcd_calc = i[7:0];
                end
            end

            // LCM(a,b) = (a / GCD(a,b)) * b
            lcm_calc = (a / gcd_calc) * b;
        end
    end

    // Registered output
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            lcm_out <= 16'd0;
        end else begin
            lcm_out <= lcm_calc;
        end
    end

endmodule