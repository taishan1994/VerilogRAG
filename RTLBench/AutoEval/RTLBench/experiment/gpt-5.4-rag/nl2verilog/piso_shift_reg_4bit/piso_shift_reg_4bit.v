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

    // 4-bit parallel-in serial-out shift register
    // Active-high reset clears the shift register and serial output.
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