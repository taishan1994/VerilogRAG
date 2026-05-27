module ddc_8bit (
    input  wire              clk,
    input  wire              rst,
    input  wire signed [7:0] x,
    output reg  signed [7:0] i,
    output reg  signed [7:0] q
);

    // 2-bit phase counter for Fs/4 quadrature mixing:
    // phase = 0 -> LO =  +1 + j0
    // phase = 1 -> LO =   0 - j1
    // phase = 2 -> LO =  -1 + j0
    // phase = 3 -> LO =   0 + j1
    reg [1:0] phase;

    always @(posedge clk) begin
        if (rst) begin
            phase <= 2'b00;
            i     <= 8'sd0;
            q     <= 8'sd0;
        end else begin
            case (phase)
                2'b00: begin
                    i <=  x;
                    q <=  8'sd0;
                end

                2'b01: begin
                    i <=  8'sd0;
                    q <= -x;
                end

                2'b10: begin
                    i <= -x;
                    q <=  8'sd0;
                end

                2'b11: begin
                    i <=  8'sd0;
                    q <=  x;
                end

                default: begin
                    i <= 8'sd0;
                    q <= 8'sd0;
                end
            endcase

            phase <= phase + 2'b01;
        end
    end

endmodule