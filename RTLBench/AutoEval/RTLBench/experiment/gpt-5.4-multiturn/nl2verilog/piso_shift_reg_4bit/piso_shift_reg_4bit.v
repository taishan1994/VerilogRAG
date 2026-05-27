// 4-bit Parallel-In Serial-Out (PISO) Shift Register
module piso_shift_reg_4bit (
    input        clk,
    input        rst,
    input        load,
    input  [3:0] d,
    output       so
);

    reg [3:0] shift_reg;

    // Serial output is the current MSB of the shift register
    assign so = shift_reg[3];

    // Load parallel data or shift left each clock cycle
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
        end else if (load) begin
            shift_reg <= d;
        end else begin
            shift_reg <= {shift_reg[2:0], 1'b0};
        end
    end

endmodule