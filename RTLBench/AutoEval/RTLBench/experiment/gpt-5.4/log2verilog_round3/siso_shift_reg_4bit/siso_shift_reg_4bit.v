module siso_shift_reg_4bit (
    input  wire clk,
    input  wire rst,
    input  wire si,
    output wire so
);

    // 4-bit serial shift register
    reg [3:0] shift_reg;

    // Synchronous active-high reset
    // On each rising edge of clk:
    // - if rst is asserted, clear the shift register
    // - otherwise, shift existing data toward MSB and load si into bit[0]
    always @(posedge clk) begin
        if (rst) begin
            shift_reg <= 4'b0000;
        end else begin
            shift_reg <= {shift_reg[2:0], si};
        end
    end

    // Serial output is taken from bit[0]
    assign so = shift_reg[0];

endmodule