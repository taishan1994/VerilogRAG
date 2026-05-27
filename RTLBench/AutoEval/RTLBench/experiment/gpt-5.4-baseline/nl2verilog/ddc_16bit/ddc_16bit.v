// 16-bit Digital Down-Converter
// Implements a simple Fs/4 quadrature mixer using the sequence:
// I_LO = {+1,  0, -1,  0}
// Q_LO = { 0, -1,  0, +1}

module ddc_16bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [15:0] x,
    output reg  signed [15:0] i,
    output reg  signed [15:0] q
);

    reg [1:0] phase;
    wire signed [15:0] neg_x;

    assign neg_x = ~x + 16'sd1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'b00;
            i     <= 16'sd0;
            q     <= 16'sd0;
        end else begin
            case (phase)
                2'b00: begin
                    // I = +x, Q = 0
                    i <= x;
                    q <= 16'sd0;
                end

                2'b01: begin
                    // I = 0, Q = -x
                    i <= 16'sd0;
                    q <= neg_x;
                end

                2'b10: begin
                    // I = -x, Q = 0
                    i <= neg_x;
                    q <= 16'sd0;
                end

                2'b11: begin
                    // I = 0, Q = +x
                    i <= 16'sd0;
                    q <= x;
                end

                default: begin
                    i <= 16'sd0;
                    q <= 16'sd0;
                end
            endcase

            phase <= phase + 2'b01;
        end
    end

endmodule