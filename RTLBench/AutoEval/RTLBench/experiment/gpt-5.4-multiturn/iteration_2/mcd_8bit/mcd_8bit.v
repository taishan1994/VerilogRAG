module mcd_8bit (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] a,
    input  wire [7:0] b,
    output reg  [15:0] mcd_out
);

    // Internal registers used by the iterative Euclidean algorithm
    reg [7:0] x;
    reg [7:0] y;
    reg [7:0] prev_a;
    reg [7:0] prev_b;
    reg       busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x       <= 8'd0;
            y       <= 8'd0;
            prev_a  <= 8'd0;
            prev_b  <= 8'd0;
            busy    <= 1'b0;
            mcd_out <= 16'd0;
        end else begin
            // Restart calculation whenever inputs change
            if ((a != prev_a) || (b != prev_b)) begin
                prev_a <= a;
                prev_b <= b;
                x      <= a;
                y      <= b;
                busy   <= 1'b1;

                // Default output while calculation is in progress
                if ((a == 8'd0) && (b == 8'd0)) begin
                    mcd_out <= 16'd0;
                    busy    <= 1'b0;
                end else begin
                    mcd_out <= 16'd0;
                end
            end else if (busy) begin
                // Euclidean algorithm using repeated subtraction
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
                    // x == y, GCD found
                    mcd_out <= {8'd0, x};
                    busy    <= 1'b0;
                end
            end
        end
    end

endmodule