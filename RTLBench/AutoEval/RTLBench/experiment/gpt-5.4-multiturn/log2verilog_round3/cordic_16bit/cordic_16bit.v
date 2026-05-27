module cordic_16bit (
    input             clk,
    input             rst,
    input      [15:0] z,
    output reg [15:0] sin,
    output reg [15:0] cos
);

    // ------------------------------------------------------------------------
    // 16-bit sine/cosine generator
    //
    // Angle encoding:
    //   16'h0000 =   0 deg
    //   16'h4000 =  90 deg
    //   16'h8000 = 180 deg
    //   16'hC000 = 270 deg
    //
    // Output encoding:
    //   sin/cos are 16-bit signed two's-complement values.
    //   Full-scale magnitude = 4974 = 16'h136E.
    //
    // Notes:
    //   - Outputs are registered on clk.
    //   - A quarter-wave sine ROM is generated at time 0 using $sin.
    //   - Full 0..360 degree coverage is obtained by quadrant symmetry.
    // ------------------------------------------------------------------------

    localparam integer AMP      = 4974;
    localparam integer QTR_TURN = 16384;

    integer i;
    integer idx;
    reg signed [15:0] sin_qtr [0:QTR_TURN];

    real pi;
    real ang;
    real val;

    reg signed [15:0] sin_next;
    reg signed [15:0] cos_next;

    // ------------------------------------------------------------------------
    // Build quarter-wave sine lookup table:
    //   sin_qtr[k] = round( AMP * sin( (pi/2) * k / 16384 ) )
    // ------------------------------------------------------------------------
    initial begin
        pi = 3.14159265358979323846;
        for (i = 0; i <= QTR_TURN; i = i + 1) begin
            ang = (pi * i) / (2.0 * QTR_TURN);
            val = AMP * $sin(ang);
            sin_qtr[i] = $rtoi(val + 0.5);
        end
    end

    // ------------------------------------------------------------------------
    // Registered outputs
    // ------------------------------------------------------------------------
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sin <= 16'd0;
            cos <= 16'd0;
        end else begin
            idx = z[13:0];

            case (z[15:14])
                2'b00: begin
                    //   0 ..  90 deg
                    sin_next =  sin_qtr[idx];
                    cos_next =  sin_qtr[QTR_TURN - idx];
                end

                2'b01: begin
                    //  90 .. 180 deg
                    sin_next =  sin_qtr[QTR_TURN - idx];
                    cos_next = -sin_qtr[idx];
                end

                2'b10: begin
                    // 180 .. 270 deg
                    sin_next = -sin_qtr[idx];
                    cos_next = -sin_qtr[QTR_TURN - idx];
                end

                default: begin
                    // 270 .. 360 deg
                    sin_next = -sin_qtr[QTR_TURN - idx];
                    cos_next =  sin_qtr[idx];
                end
            endcase

            sin <= sin_next[15:0];
            cos <= cos_next[15:0];
        end
    end

endmodule