module lcm_8bit (
    input              clk,
    input              rst,
    input      [7:0]   a,
    input      [7:0]   b,
    output reg [15:0]  lcm_out
);

    // State encoding
    localparam IDLE = 2'd0;
    localparam GCD  = 2'd1;
    localparam DONE = 2'd2;

    reg [1:0]  state;

    // Registers used for GCD calculation
    reg [7:0]  a_reg;
    reg [7:0]  b_reg;
    reg [7:0]  gcd_x;
    reg [7:0]  gcd_y;
    reg [7:0]  gcd_val;

    // Product of inputs for LCM = (a * b) / GCD(a,b)
    reg [15:0] product_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state      <= IDLE;
            a_reg      <= 8'd0;
            b_reg      <= 8'd0;
            gcd_x      <= 8'd0;
            gcd_y      <= 8'd0;
            gcd_val    <= 8'd0;
            product_reg<= 16'd0;
            lcm_out    <= 16'd0;
        end else begin
            case (state)
                IDLE: begin
                    // Latch inputs and initialize computation
                    a_reg       <= a;
                    b_reg       <= b;
                    gcd_x       <= a;
                    gcd_y       <= b;
                    product_reg <= a * b;

                    // If either input is zero, LCM is zero
                    if ((a == 8'd0) || (b == 8'd0)) begin
                        gcd_val <= 8'd0;
                        lcm_out <= 16'd0;
                        state   <= DONE;
                    end else begin
                        state   <= GCD;
                    end
                end

                GCD: begin
                    // Euclidean algorithm using repeated subtraction
                    if (gcd_x > gcd_y) begin
                        gcd_x <= gcd_x - gcd_y;
                    end else if (gcd_y > gcd_x) begin
                        gcd_y <= gcd_y - gcd_x;
                    end else begin
                        // gcd_x == gcd_y => GCD found
                        gcd_val <= gcd_x;
                        lcm_out <= product_reg / gcd_x;
                        state   <= DONE;
                    end
                end

                DONE: begin
                    // Hold result for one cycle, then automatically start
                    // a new calculation using current input values.
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule