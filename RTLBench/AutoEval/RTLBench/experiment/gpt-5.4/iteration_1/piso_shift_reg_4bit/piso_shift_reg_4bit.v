module piso_shift_reg_4bit (
    input  wire       clk,
    input  wire       rst,
    input  wire       load,
    input  wire [3:0] d,
    output wire       so
);

    reg [3:0] shift_reg;

    // 4-bit Parallel-In Serial-Out shift register
    // - Asynchronous active-high reset clears the register.
    // - When load is asserted, parallel data d[3:0] is loaded.
    // - Otherwise, the register shifts right by one bit.
    // - Serial output is taken from the current LSB, so bits are sent
    //   out in the order d[0], d[1], d[2], d[3].
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
        end else if (load) begin
            shift_reg <= d;
        end else begin
            shift_reg <= {1'b0, shift_reg[3:1]};
        end
    end

    // Current serial output bit
    assign so = shift_reg[0];

endmodule