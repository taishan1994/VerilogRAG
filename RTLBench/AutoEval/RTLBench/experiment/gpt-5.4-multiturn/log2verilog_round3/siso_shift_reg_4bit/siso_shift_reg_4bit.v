module siso_shift_reg_4bit (
    input  wire clk,
    input  wire rst,
    input  wire si,
    output reg  so
);

    // 4-bit shift register storage
    reg [3:0] shift_reg;

    // 4-bit Serial-In Serial-Out shift register
    // - Asynchronous active-high reset clears the register and output
    // - On each rising clock edge:
    //   1) Present on 'so' the bit being shifted out (current MSB)
    //   2) Shift left and load 'si' into the LSB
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