module edge_detect (
    input  wire clk,
    input  wire rst,
    input  wire a,
    output reg  rise,
    output reg  down
);

    reg a_d;

    // Edge detection:
    // rise is asserted for one clock cycle on a 0->1 transition of 'a'
    // down is asserted for one clock cycle on a 1->0 transition of 'a'
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            a_d  <= 1'b0;
            rise <= 1'b0;
            down <= 1'b0;
        end else begin
            rise <= (~a_d) & a;
            down <= a_d & (~a);
            a_d  <= a;
        end
    end

endmodule