module pipo_shift_reg_4bit (
    input        clk,
    input        rst,
    input        load,
    input  [3:0] d,
    output reg [3:0] q
);

    // 4-bit parallel-in parallel-out register
    // Asynchronous active-high reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            q <= 4'b0000;
        end else if (load) begin
            q <= d;
        end
    end

endmodule