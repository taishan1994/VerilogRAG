module div3 (
    input  wire clk,
    input  wire rst,
    output wire clk_out
);

    // 2-bit counter is sufficient to count 0,1,2
    reg [1:0] cnt;

    // Divide-by-3 counter
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 2'd0;
        end else begin
            if (cnt == 2'd2)
                cnt <= 2'd0;
            else
                cnt <= cnt + 2'd1;
        end
    end

    // Output clock: high for one cycle every three input clock cycles
    assign clk_out = (cnt == 2'd0);

endmodule