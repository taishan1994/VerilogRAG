// 4-bit Parallel-In Serial-Out (PISO) Shift Register
// Loads 4-bit parallel data when load is asserted.
// When load is deasserted, data shifts right and the LSB appears on so.

module piso_shift_reg_4bit (
    input        clk,
    input        rst,
    input        load,
    input  [3:0] d,
    output       so
);

    reg [3:0] shift_reg;

    // Serial output is the current LSB of the shift register
    assign so = shift_reg[0];

    // Asynchronous active-high reset
    // Parallel load has priority over shifting
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
        end else if (load) begin
            shift_reg <= d;
        end else begin
            // Shift right, inserting 0 into the MSB
            shift_reg <= {1'b0, shift_reg[3:1]};
        end
    end

endmodule