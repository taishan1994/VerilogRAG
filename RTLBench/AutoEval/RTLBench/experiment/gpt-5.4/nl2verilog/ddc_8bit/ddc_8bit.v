module ddc_8bit (
    input                     clk,
    input                     rst,
    input      signed [7:0]   x,
    output reg signed [7:0]   i,
    output reg signed [7:0]   q
);

    // 2-bit phase counter for quadrature LO generation.
    // LO sequence:
    // phase 0: cos=+1, sin= 0
    // phase 1: cos= 0, sin=-1
    // phase 2: cos=-1, sin= 0
    // phase 3: cos= 0, sin=+1
    reg [1:0] phase;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'b00;
            i     <= 8'sd0;
            q     <= 8'sd0;
        end else begin
            case (phase)
                2'b00: begin
                    i <=  x;        // I = +x
                    q <=  8'sd0;    // Q =  0
                end

                2'b01: begin
                    i <=  8'sd0;    // I =  0
                    q <= -x;        // Q = -x
                end

                2'b10: begin
                    i <= -x;        // I = -x
                    q <=  8'sd0;    // Q =  0
                end

                2'b11: begin
                    i <=  8'sd0;    // I =  0
                    q <=  x;        // Q = +x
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