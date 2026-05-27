module ddc_32bit (
    input               clk,
    input               rst,
    input      [31:0]   x,
    output reg [31:0]   i,
    output reg [31:0]   q
);

    // ------------------------------------------------------------------------
    // 32-bit digital down-converter using an Fs/4 quadrature local oscillator.
    //
    // LO sequences:
    //   cos: +1,  0, -1,  0, ...
    //   sin:  0, -1,  0, +1, ...
    //
    // Mixing result each clock:
    //   phase 0 : I = +x, Q =  0
    //   phase 1 : I =  0, Q = -x
    //   phase 2 : I = -x, Q =  0
    //   phase 3 : I =  0, Q = +x
    //
    // This implementation is multiplier-free and uses only sign inversion
    // and zeroing, which is efficient for an Fs/4 mixer.
    // ------------------------------------------------------------------------

    reg [1:0] phase;

    // Internal signed representations for proper two's-complement negation.
    wire signed [31:0] x_s;
    reg  signed [31:0] i_s;
    reg  signed [31:0] q_s;

    assign x_s = x;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phase <= 2'd0;
            i_s   <= 32'sd0;
            q_s   <= 32'sd0;
        end else begin
            case (phase)
                2'd0: begin
                    i_s   <=  x_s;
                    q_s   <=  32'sd0;
                    phase <= 2'd1;
                end

                2'd1: begin
                    i_s   <=  32'sd0;
                    q_s   <= -x_s;
                    phase <= 2'd2;
                end

                2'd2: begin
                    i_s   <= -x_s;
                    q_s   <=  32'sd0;
                    phase <= 2'd3;
                end

                2'd3: begin
                    i_s   <=  32'sd0;
                    q_s   <=  x_s;
                    phase <= 2'd0;
                end

                default: begin
                    i_s   <= 32'sd0;
                    q_s   <= 32'sd0;
                    phase <= 2'd0;
                end
            endcase
        end
    end

    // Drive output ports from internal signed signals.
    always @(*) begin
        i = i_s;
        q = q_s;
    end

endmodule