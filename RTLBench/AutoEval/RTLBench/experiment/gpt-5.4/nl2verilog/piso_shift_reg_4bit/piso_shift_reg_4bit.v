module piso_shift_reg_4bit (
    clk,
    rst,
    load,
    d,
    so
);

    input        clk;
    input        rst;
    input        load;
    input  [3:0] d;
    output reg   so;

    reg [3:0] shift_reg;

    // 4-bit Parallel-In Serial-Out shift register
    // On reset, clear the shift register and serial output.
    // On load, capture parallel input d[3:0].
    // Otherwise, shift left and output the current MSB on so.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg <= 4'b0000;
            so        <= 1'b0;
        end else if (load) begin
            shift_reg <= d;
        end else begin
            so        <= shift_reg[3];
            shift_reg <= {shift_reg[2:0], 1'b0};
        end
    end

endmodule