module siso_shift_reg_4bit (
    input  wire clk,
    input  wire rst,
    input  wire si,
    output wire so
);

    // 4-bit shift register storage
    reg [3:0] shift_reg;

    // Shift register operation:
    // - Asynchronous active-high reset clears the register
    // - On each rising clock edge, shift left and load 'si' into the LSB
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
        end else begin
            shift_reg <= {shift_reg[2:0], si};
        end
    end

    // Serial output is taken from the MSB of the shift register.
    // This reflects the bit currently shifted out after each clock.
    assign so = shift_reg[3];

endmodule