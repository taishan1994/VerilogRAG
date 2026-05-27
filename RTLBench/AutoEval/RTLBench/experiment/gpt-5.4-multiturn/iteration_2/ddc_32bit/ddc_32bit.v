module ddc_32bit (
    input               clk,
    input               rst,
    input      [31:0]   x,
    output reg [31:0]   i,
    output reg [31:0]   q
);

    // ------------------------------------------------------------------------
    // 32-bit digital down-converter using an Fs/4 local oscillator.
    //
    // Mixer sequence:
    //   phase 0 : I = +x, Q =  0
    //   phase 1 : I =  0, Q = -x
    //   phase 2 : I = -x, Q =  0
    //   phase 3 : I =  0, Q = +x
    //
    // This implementation avoids multipliers by using only sign inversion
    // and zeroing, which is efficient for an Fs/4 quadrature mixer.
    // ------------------------------------------------------------------------

    reg  [1:0] phase;
    wire signed [31:0] x_s;

    assign x_s = $signed(x);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'd0;
            i     <= 32'd0;
            q     <= 32'd0;
        end else begin
            case (phase)
                2'd0: begin
                    i     <= x_s;
                    q     <= 32'd0;
                    phase <= 2'd1;
                end

                2'd1: begin
                    i     <= 32'd0;
                    q     <= -x_s;
                    phase <= 2'd2;
                end

                2'd2: begin
                    i     <= -x_s;
                    q     <= 32'd0;
                    phase <= 2'd3;
                end

                2'd3: begin
                    i     <= 32'd0;
                    q     <= x_s;
                    phase <= 2'd0;
                end

                default: begin
                    // Self-recovery if phase is unknown and reset was not applied.
                    i     <= x_s;
                    q     <= 32'd0;
                    phase <= 2'd1;
                end
            endcase
        end
    end

endmodule