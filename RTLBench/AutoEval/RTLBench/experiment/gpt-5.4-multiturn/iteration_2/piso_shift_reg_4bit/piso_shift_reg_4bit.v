// 4-bit Parallel-In Serial-Out (PISO) Shift Register
// - Asynchronous active-high reset
// - When load is asserted, 4-bit parallel data is loaded into the register
// - When load is deasserted, the register shifts right
// - The serial output presents the bit shifted out on each clock

module piso_shift_reg_4bit (
    input        clk,
    input        rst,
    input        load,
    input  [3:0] d,
    output reg   so
);

    reg [3:0] shift_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
            so        <= 1'b0;
        end else if (load) begin
            shift_reg <= d;
            so        <= d[0];
        end else begin
            // Output the current LSB, then shift right
            so        <= shift_reg[0];
            shift_reg <= {1'b0, shift_reg[3:1]};
        end
    end

endmodule