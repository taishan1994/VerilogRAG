module mcd_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] a,
    input  wire [7:0] b,
    output reg  [15:0] mcd_out
);

    // Internal registers used by the iterative GCD calculation
    reg [7:0] x;
    reg [7:0] y;
    reg [7:0] last_a;
    reg [7:0] last_b;
    reg       busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x       <= 8'd0;
            y       <= 8'd0;
            last_a  <= 8'd0;
            last_b  <= 8'd0;
            busy    <= 1'b0;
            mcd_out <= 16'd0;
        end else begin
            // Restart computation whenever inputs change
            if ((a != last_a) || (b != last_b)) begin
                last_a <= a;
                last_b <= b;
                x      <= a;
                y      <= b;
                busy   <= 1'b1;

                // Optional immediate handling for zero-input cases
                if (a == 8'd0)
                    mcd_out <= {8'd0, b};
                else if (b == 8'd0)
                    mcd_out <= {8'd0, a};
            end
            // Perform iterative Euclidean algorithm using subtraction
            else if (busy) begin
                if (x == 8'd0) begin
                    mcd_out <= {8'd0, y};
                    busy    <= 1'b0;
                end else if (y == 8'd0) begin
                    mcd_out <= {8'd0, x};
                    busy    <= 1'b0;
                end else if (x > y) begin
                    x <= x - y;
                end else if (y > x) begin
                    y <= y - x;
                end else begin
                    // x == y => GCD found
                    mcd_out <= {8'd0, x};
                    busy    <= 1'b0;
                end
            end
        end
    end

endmodule