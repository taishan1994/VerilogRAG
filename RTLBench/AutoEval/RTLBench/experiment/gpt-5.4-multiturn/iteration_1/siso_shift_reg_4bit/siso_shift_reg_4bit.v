module siso_shift_reg_4bit (
    input  wire clk,
    input  wire rst,
    input  wire si,
    output reg  so
);

    // 4-bit shift register storage
    reg [3:0] shift_reg;

    // On each rising clock edge:
    // - if reset is asserted, clear the register and output
    // - otherwise, shift in the serial input at the LSB side
    //   and present the bit shifted out from the MSB on 'so'
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
            so        <= 1'b0;
        end else begin
            so        <= shift_reg[3];
            shift_reg <= {shift_reg[2:0], si};
        end
    end

endmodule