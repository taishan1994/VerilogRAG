// 8-bit GPIO module
// dir[i] = 1: drive io[i] with din[i]
// dir[i] = 0: set io[i] to high-impedance and sample its value into dout[i]

module gpio_8bit (
    input             clk,
    input             rst,
    input      [7:0]  dir,
    input      [7:0]  din,
    output reg [7:0]  dout,
    inout      [7:0]  io
);

    reg [7:0] out_reg;

    // Register output data and input sample
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            out_reg <= 8'b0000_0000;
            dout    <= 8'b0000_0000;
        end else begin
            out_reg <= din;
            dout    <= io;
        end
    end

    // Tri-state control for GPIO pins
    assign io[0] = dir[0] ? out_reg[0] : 1'bz;
    assign io[1] = dir[1] ? out_reg[1] : 1'bz;
    assign io[2] = dir[2] ? out_reg[2] : 1'bz;
    assign io[3] = dir[3] ? out_reg[3] : 1'bz;
    assign io[4] = dir[4] ? out_reg[4] : 1'bz;
    assign io[5] = dir[5] ? out_reg[5] : 1'bz;
    assign io[6] = dir[6] ? out_reg[6] : 1'bz;
    assign io[7] = dir[7] ? out_reg[7] : 1'bz;

endmodule