module ddc_32bit (
    input              clk,
    input              rst,
    input      [31:0]  x,
    output reg [31:0]  i,
    output reg [31:0]  q
);

    // 2-bit phase counter generates a quadrature LO at Fs/4:
    // phase 0: cos= 1, sin= 0
    // phase 1: cos= 0, sin= 1
    // phase 2: cos=-1, sin= 0
    // phase 3: cos= 0, sin=-1
    reg [1:0] phase;

    // Signed view of input for arithmetic operations
    wire signed [31:0] x_s;
    assign x_s = x;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'b00;
            i     <= 32'd0;
            q     <= 32'd0;
        end else begin
            case (phase)
                2'b00: begin
                    // I =  x, Q =  0
                    i <= x_s;
                    q <= 32'sd0;
                end

                2'b01: begin
                    // I =  0, Q = -x
                    i <= 32'sd0;
                    q <= -x_s;
                end

                2'b10: begin
                    // I = -x, Q =  0
                    i <= -x_s;
                    q <= 32'sd0;
                end

                2'b11: begin
                    // I =  0, Q =  x
                    i <= 32'sd0;
                    q <= x_s;
                end

                default: begin
                    i <= 32'd0;
                    q <= 32'd0;
                end
            endcase

            phase <= phase + 2'b01;
        end
    end

endmodule