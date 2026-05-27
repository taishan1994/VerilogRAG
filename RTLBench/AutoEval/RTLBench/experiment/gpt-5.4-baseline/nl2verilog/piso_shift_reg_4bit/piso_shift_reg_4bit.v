module piso_shift_reg_4bit (
    input        clk,
    input        rst,
    input        load,
    input  [3:0] d,
    output       so
);

    reg [3:0] shift_reg;

    // Serial output is taken from the MSB of the shift register
    assign so = shift_reg[3];

    // Synchronous shift register with asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
        end else if (load) begin
            // Load parallel input data
            shift_reg <= d;
        end else begin
            // Shift left, inserting 0 into LSB
            shift_reg <= {shift_reg[2:0], 1'b0};
        end
    end

endmodule