module edge_detect (
    input  wire clk,
    input  wire rst,
    input  wire a,
    output reg  rise,
    output reg  down
);

    reg a_d;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_d   <= 1'b0;
            rise  <= 1'b0;
            down  <= 1'b0;
        end else begin
            rise  <=  a & ~a_d;
            down  <= ~a &  a_d;
            a_d   <= a;
        end
    end

endmodule