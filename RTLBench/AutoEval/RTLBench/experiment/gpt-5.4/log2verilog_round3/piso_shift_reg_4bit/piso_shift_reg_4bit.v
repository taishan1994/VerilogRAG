module piso_shift_reg_4bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       load,
    input  wire [3:0] d,
    output reg        so
);

    reg [3:0] shift_reg;

    // 4-bit Parallel-In Serial-Out shift register
    // - Asynchronous active-high reset clears the register and serial output.
    // - When load is asserted, parallel data d[3:0] is loaded into the register.
    // - When load is deasserted, the register shifts right by one bit.
    // - Serial data is shifted out LSB first: d[0], d[1], d[2], d[3].
    // - The serial output is registered so the bit shifted out on each clock
    //   is the current LSB before the shift occurs.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
            so        <= 1'b0;
        end else if (load) begin
            shift_reg <= d;
        end else begin
            so        <= shift_reg[0];
            shift_reg <= {1'b0, shift_reg[3:1]};
        end
    end

endmodule