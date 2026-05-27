module siso_shift_reg_4bit (
    input  wire clk,
    input  wire rst,
    input  wire si,
    output reg  so
);

    // 4-bit storage for the serial shift register stages
    reg [3:0] shift_reg;

    // 4-bit serial-in serial-out shift register
    // Synchronous active-high reset
    //
    // The serial output is the bit shifted out of the last stage.
    // Therefore, 'so' is updated with the previous MSB value before
    // the register shifts in the new serial input bit.
    always @(posedge clk) begin
        if (rst) begin
            shift_reg <= 4'b0000;
            so       <= 1'b0;
        end else begin
            so       <= shift_reg[3];
            shift_reg <= {shift_reg[2:0], si};
        end
    end

endmodule