module siso_shift_reg_4bit (
    input  wire clk,
    input  wire rst,
    input  wire si,
    output wire so
);

    // 4-bit shift register storage
    reg [3:0] shift_reg;

    // Serial-in serial-out shift register
    // Active-high asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
        end else begin
            shift_reg <= {shift_reg[2:0], si};
        end
    end

    // Serial output is the oldest bit in the register
    assign so = shift_reg[3];

endmodule