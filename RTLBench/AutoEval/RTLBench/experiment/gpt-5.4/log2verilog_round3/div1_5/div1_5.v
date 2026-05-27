module div1_5 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    // ------------------------------------------------------------------
    // Divide-by-1.5 clock generator
    //
    // A divide-by-1.5 clock has an output period equal to 3 input
    // half-cycles:
    //
    //     T(clk_out) = 1.5 * T(clk)
    //     F(clk_out) = F(clk) / 1.5 = 2/3 * F(clk)
    //
    // To realize this in simple RTL, the output is updated on both the
    // rising and falling edges of the input clock. A modulo-3 half-cycle
    // counter generates the repeating output pattern:
    //
    //     clk_out = 1, 0, 1, 1, 0, 1, ...
    //
    // over successive input half-cycles. This produces the required
    // divide-by-1.5 frequency with a non-50% duty cycle.
    // ------------------------------------------------------------------

    reg [1:0] half_count;

    always @(posedge clk or negedge clk or posedge rst) begin
        if (rst) begin
            half_count <= 2'd0;
            clk_out    <= 1'b0;
        end else begin
            case (half_count)
                2'd0: begin
                    half_count <= 2'd1;
                    clk_out    <= 1'b1;
                end
                2'd1: begin
                    half_count <= 2'd2;
                    clk_out    <= 1'b0;
                end
                default: begin
                    half_count <= 2'd0;
                    clk_out    <= 1'b1;
                end
            endcase
        end
    end

endmodule