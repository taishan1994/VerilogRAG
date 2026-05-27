// Synchronous D flip-flop with active-high reset and enable
module d_ff_en (
    input  wire clk,
    input  wire rst,
    input  wire d,
    input  wire en,
    output reg  q
);

    always @(posedge clk) begin
        if (rst)
            q <= 1'b0;
        else if (en)
            q <= d;
    end

endmodule