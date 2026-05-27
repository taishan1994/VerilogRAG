// 32-bit Digital Down-Converter (DDC)
// Implements quadrature mixing using an Fs/4 numerically controlled oscillator:
//   cos(n) = {+1, 0, -1, 0, ...}
//   sin(n) = {0, -1, 0, +1, ...}
// This avoids multipliers and is fully synthesizable.

module ddc_32bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [31:0] x,
    output reg  signed [31:0] i,
    output reg  signed [31:0] q
);

    reg [1:0] phase;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'b00;
            i     <= 32'sd0;
            q     <= 32'sd0;
        end else begin
            case (phase)
                2'b00: begin
                    // LO = cos: +1, sin:  0
                    i <= x;
                    q <= 32'sd0;
                end

                2'b01: begin
                    // LO = cos:  0, sin: -1
                    i <= 32'sd0;
                    q <= -x;
                end

                2'b10: begin
                    // LO = cos: -1, sin:  0
                    i <= -x;
                    q <= 32'sd0;
                end

                2'b11: begin
                    // LO = cos:  0, sin: +1
                    i <= 32'sd0;
                    q <= x;
                end

                default: begin
                    i <= 32'sd0;
                    q <= 32'sd0;
                end
            endcase

            phase <= phase + 2'b01;
        end
    end

endmodule