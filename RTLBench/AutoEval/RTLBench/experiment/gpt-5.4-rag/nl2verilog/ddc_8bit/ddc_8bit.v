module ddc_8bit (
    input              clk,
    input              rst,
    input      [7:0]   x,
    output reg [7:0]   i,
    output reg [7:0]   q
);

    // 2-bit phase counter for a simple Fs/4 digital down-converter
    // LO sequences:
    //   cos:  1,  0, -1,  0
    //   sin:  0, -1,  0,  1
    reg [1:0] phase;

    // Treat input as signed 8-bit data
    wire signed [7:0] x_s;
    assign x_s = x;

    // Precompute negated input
    wire signed [7:0] neg_x_s;
    assign neg_x_s = -x_s;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'b00;
            i     <= 8'd0;
            q     <= 8'd0;
        end else begin
            // Mix input with quadrature LO
            case (phase)
                2'b00: begin
                    // cos =  1, sin =  0
                    i <= x_s;
                    q <= 8'sd0;
                end

                2'b01: begin
                    // cos =  0, sin = -1
                    i <= 8'sd0;
                    q <= neg_x_s;
                end

                2'b10: begin
                    // cos = -1, sin =  0
                    i <= neg_x_s;
                    q <= 8'sd0;
                end

                2'b11: begin
                    // cos =  0, sin =  1
                    i <= 8'sd0;
                    q <= x_s;
                end

                default: begin
                    i <= 8'sd0;
                    q <= 8'sd0;
                end
            endcase

            // Advance LO phase every clock
            phase <= phase + 2'b01;
        end
    end

endmodule