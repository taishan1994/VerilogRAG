module div1_5 (
    input  wire clk,
    input  wire rst,
    output reg  clk_out
);

    // 2-bit counter that advances on both clock edges.
    // State sequence: 0 -> 1 -> 2 -> 0 ...
    // clk_out pattern per half-cycle: 1, 1, 0, repeating
    // This creates an average divide-by-1.5 clock (f_out = 2/3 * f_in).
    reg [1:0] edge_cnt;

    always @(posedge clk or negedge clk or posedge rst) begin
        if (rst) begin
            edge_cnt <= 2'd0;
            clk_out  <= 1'b0;
        end else begin
            case (edge_cnt)
                2'd0: begin
                    edge_cnt <= 2'd1;
                    clk_out  <= 1'b1;
                end

                2'd1: begin
                    edge_cnt <= 2'd2;
                    clk_out  <= 1'b1;
                end

                default: begin
                    edge_cnt <= 2'd0;
                    clk_out  <= 1'b0;
                end
            endcase
        end
    end

endmodule